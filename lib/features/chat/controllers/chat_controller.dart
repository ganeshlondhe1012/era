import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/ai/providers/ai_provider.dart';
import '../../ai/controllers/ai_settings_controller.dart';
import '../../documents/models/document_attachment.dart';
import '../../memory/models/memory.dart';
import '../../memory/services/memory_extractor.dart';
import '../../memory/services/memory_service.dart';
import '../models/chat.dart';
import '../models/message.dart';
import '../repository/chat_repository.dart';
import '../repository/sqlite_chat_repository.dart';
import '../services/chat_export_service.dart';
import '../services/prompt_builder.dart';

class ChatController extends ChangeNotifier {
  ChatController({required this._provider, required this._aiSettings}) {
    _ready = _load();
  }

  final AIProvider _provider;
  final AISettingsController _aiSettings;

  final ChatRepository _repository = SqliteChatRepository();
  final MemoryService _memoryService = MemoryService();

  late final Future<void> _ready;

  List<Chat> _chats = [_emptyChat()];

  // We remember the open chat by id, because its position in the list
  // changes when chats are added, pinned or deleted.
  late String _currentChatId = _chats.first.id;

  String _searchQuery = '';

  // Set only while a reply is being generated.
  StreamSubscription<String>? _reply;
  Completer<void>? _replyDone;
  String? _replyChatId;

  // ---------------------------------------------------------------- Getters

  List<Chat> get chats => List.unmodifiable(_chats);

  Chat get currentChat => _findChat(_currentChatId)!;

  List<Message> get messages => currentChat.messages;

  bool get hasMessages => messages.isNotEmpty;

  bool get isGenerating => _replyDone != null;

  List<Memory> get memories => _memoryService.memories;

  List<Chat> get filteredChats {
    final query = _searchQuery.trim().toLowerCase();

    return _chats
        .where((chat) => chat.title.toLowerCase().contains(query))
        .toList();
  }

  int get totalChats => _chats.length;

  int get totalMessages =>
      _chats.fold(0, (total, chat) => total + chat.messages.length);

  /// Size of the saved chats, for example "12.5 KB".
  String get estimatedStorage {
    final json = jsonEncode(_chats.map((chat) => chat.toMap()).toList());
    final kilobytes = utf8.encode(json).length / 1024;

    return kilobytes < 1024
        ? '${kilobytes.toStringAsFixed(1)} KB'
        : '${(kilobytes / 1024).toStringAsFixed(1)} MB';
  }

  // --------------------------------------------------------- Managing chats

  void switchChat(String chatId) {
    _currentChatId = chatId;
    notifyListeners();
  }

  Future<void> createNewChat() async {
    await _ready;

    // Don't pile up empty chats.
    if (!hasMessages && currentChat.title == 'New Chat') return;

    final chat = _emptyChat();
    _chats.add(chat);
    _currentChatId = chat.id;

    await _saveAndNotify();
  }

  Future<void> renameChat(String chatId, String title) async {
    if (title.trim().isEmpty) return;

    _changeChat(chatId, (chat) => chat.copyWith(title: title.trim()));
    await _saveAndNotify();
  }

  Future<void> togglePin(String chatId) async {
    _changeChat(chatId, (chat) => chat.copyWith(isPinned: !chat.isPinned));
    await _saveAndNotify();
  }

  Future<void> duplicateChat(String chatId) async {
    final original = _findChat(chatId);
    if (original == null) return;

    final copy = original.copyWith(
      id: _newId(),
      title: '${original.title} (Copy)',
      createdAt: DateTime.now(),
    );

    _chats.add(copy);
    _currentChatId = copy.id;

    await _saveAndNotify();
  }

  Future<void> deleteChat(String chatId) async {
    if (_replyChatId == chatId) stopGeneration();

    _chats.removeWhere((chat) => chat.id == chatId);
    if (_chats.isEmpty) _chats.add(_emptyChat());
    if (_currentChatId == chatId) _currentChatId = _chats.first.id;

    await _saveAndNotify();
  }

  Future<void> clearAllChats() async {
    stopGeneration();

    _chats = [_emptyChat()];
    _currentChatId = _chats.first.id;

    await _saveAndNotify();
  }

  Future<void> exportAllChats() async {
    for (final chat in _chats) {
      await const ChatExportService().exportMarkdown(chat);
    }
  }

  void searchChats(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> clearMemories() async {
    await _memoryService.clear();
    notifyListeners();
  }

  // --------------------------------------------------------------- Messages

  Future<void> sendMessage(String text, {DocumentAttachment? document}) async {
    await _ready;

    final prompt = text.trim();
    if (prompt.isEmpty || isGenerating) return;

    if (currentChat.title == 'New Chat') {
      _changeChat(
        _currentChatId,
        (chat) => chat.copyWith(title: _titleFrom(prompt)),
      );
    }

    _addMessage(_currentChatId, prompt, isUser: true);

    await _generateReply(
      _currentChatId,
      document,
      newMemories: const MemoryExtractor().extract(prompt),
    );
  }

  /// Throws away the last reply and asks the model again.
  Future<void> regenerateReply({DocumentAttachment? document}) async {
    if (isGenerating || !messages.any((message) => message.isUser)) return;

    final lastQuestion = messages.lastIndexWhere((message) => message.isUser);

    _changeChat(
      _currentChatId,
      (chat) =>
          chat.copyWith(messages: chat.messages.sublist(0, lastQuestion + 1)),
    );

    await _generateReply(_currentChatId, document);
  }

  void stopGeneration() {
    _reply?.cancel();
    _finishReply();
  }

  /// Asks the model for a reply and writes it into the given chat,
  /// even if the user opens another chat in the meantime.
  Future<void> _generateReply(
    String chatId,
    DocumentAttachment? document, {
    List<Memory> newMemories = const [],
  }) async {
    final done = Completer<void>();
    _replyDone = done;
    _replyChatId = chatId;
    notifyListeners();

    var reply = '';

    try {
      await _memoryService.addMemories(newMemories);

      // Ollama may have been started after Era, so look for models again.
      if (_aiSettings.settings.model.isEmpty) await _aiSettings.refreshModels();
      if (_aiSettings.settings.model.isEmpty) {
        throw Exception(
          'No chat model found. Start Ollama and run: ollama pull phi3:mini',
        );
      }

      // The user may have pressed stop or deleted the chat by now.
      if (!done.isCompleted) {
        final prompt = const PromptBuilder().build(
          history: _findChat(chatId)!.messages,
          memories: memories,
          document: document,
          contextLength: _aiSettings.settings.contextLength,
        );

        _reply = _provider
            .chat(messages: prompt, settings: _aiSettings.settings)
            .listen(
              (text) {
                if (reply.isEmpty) _addMessage(chatId, '');
                reply += text;
                _updateLastMessage(chatId, reply);
              },
              onError: (Object error) {
                _addMessage(chatId, _errorText(error), isError: true);
                _finishReply();
              },
              onDone: _finishReply,
              cancelOnError: true,
            );
      }

      await done.future;
    } catch (error) {
      if (!done.isCompleted) {
        _addMessage(chatId, _errorText(error), isError: true);
        _finishReply();
      }
    }

    await _saveAndNotify();
  }

  void _finishReply() {
    final done = _replyDone;

    _reply = null;
    _replyDone = null;
    _replyChatId = null;

    if (done != null && !done.isCompleted) done.complete();
    notifyListeners();
  }

  // ---------------------------------------------------------------- Helpers

  static String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  static Chat _emptyChat() {
    return Chat(
      id: _newId(),
      title: 'New Chat',
      createdAt: DateTime.now(),
      messages: const [],
    );
  }

  /// Uses the first 40 characters of the first message as the chat title.
  static String _titleFrom(String prompt) {
    final title = prompt.replaceAll(RegExp(r'\s+'), ' ');

    return title.length > 40 ? '${title.substring(0, 40).trim()}...' : title;
  }

  static String _errorText(Object error) {
    return 'Error: ${error.toString().replaceFirst('Exception: ', '')}';
  }

  Chat? _findChat(String chatId) {
    for (final chat in _chats) {
      if (chat.id == chatId) return chat;
    }
    return null;
  }

  void _changeChat(String chatId, Chat Function(Chat chat) change) {
    final index = _chats.indexWhere((chat) => chat.id == chatId);
    if (index != -1) _chats[index] = change(_chats[index]);
  }

  void _addMessage(
    String chatId,
    String text, {
    bool isUser = false,
    bool isError = false,
  }) {
    final message = Message(
      id: _newId(),
      text: text,
      isUser: isUser,
      isError: isError,
      createdAt: DateTime.now(),
    );

    _changeChat(
      chatId,
      (chat) => chat.copyWith(messages: [...chat.messages, message]),
    );
  }

  void _updateLastMessage(String chatId, String text) {
    _changeChat(chatId, (chat) {
      final messages = [...chat.messages];
      messages.last = messages.last.copyWith(text: text);
      return chat.copyWith(messages: messages);
    });

    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final savedChats = await _repository.loadChats();

      if (savedChats.isNotEmpty) {
        _chats = savedChats;
        _sortChats();
        _currentChatId = _chats.first.id;
      }

      await _memoryService.initialize();
    } catch (error) {
      debugPrint('Could not load saved data: $error');
    }

    notifyListeners();
  }

  Future<void> _saveAndNotify() async {
    _sortChats();
    notifyListeners();

    try {
      await _repository.saveChats(_chats);
    } catch (error) {
      debugPrint('Could not save chats: $error');
    }
  }

  /// Pinned chats first, then the newest.
  void _sortChats() {
    _chats.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  @override
  void dispose() {
    _reply?.cancel();
    super.dispose();
  }
}
