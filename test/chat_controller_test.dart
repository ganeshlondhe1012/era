import 'dart:async';

import 'package:era/features/documents/models/document_attachment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

DocumentAttachment document(String text) => DocumentAttachment(
  id: '1',
  name: 'notes.txt',
  path: 'notes.txt',
  mimeType: 'txt',
  uploadedAt: DateTime.now(),
  text: text,
);

void main() {
  SharedPreferences.setMockInitialValues({});

  group('sending messages', () {
    test('shows the reply and saves the chat', () async {
      final app = await startApp();
      await app.chat.sendMessage('Hi');
      expect(app.chat.messages.map((m) => m.text), ['Hi', 'Hello!']);

      final restarted = await startApp(keepData: true);
      expect(restarted.chat.messages.length, 2);
      expect(restarted.chat.currentChat.title, 'Hi');
    });

    test('the model sees earlier messages', () async {
      final app = await startApp();
      await app.chat.sendMessage('My dog is called Rex');
      await app.chat.sendMessage('What is my dog called?');

      expect(app.ai.lastMessages.map((m) => m['role']), [
        'system',
        'user',
        'assistant',
        'user',
      ]);
      expect(app.ai.lastPrompt, contains('Rex'));
    });

    test('uses the settings', () async {
      final app = await startApp();
      await app.settings.setModel('llama3');
      await app.settings.setTemperature(1.5);
      await app.chat.sendMessage('Hi');

      expect(app.ai.lastSettings!.model, 'llama3');
      expect(app.ai.lastSettings!.temperature, 1.5);
    });

    test('sends the attached document, cut to fit the context', () async {
      final app = await startApp();
      await app.settings.setContextLength(1024);
      await app.chat.sendMessage(
        'Summarize',
        document: document('START ${'x' * 5000} END'),
      );

      expect(app.ai.lastPrompt, contains('START'));
      expect(app.ai.lastPrompt, isNot(contains('END')));
    });

    test('very long chats keep only the newest messages', () async {
      final app = await startApp();
      await app.settings.setContextLength(1024);
      await app.chat.sendMessage('OLDEST ${'x' * 900}');
      await app.chat.sendMessage('second ${'x' * 900}');
      await app.chat.sendMessage('newest');

      expect(app.ai.lastPrompt, isNot(contains('OLDEST')));
      expect(app.ai.lastPrompt, contains('newest'));
    });

    test('shows errors, but does not send them to the model later', () async {
      final app = await startApp();
      app.ai.reply = StreamController()..addError(Exception('out of memory'));
      await app.chat.sendMessage('Hi');

      expect(app.chat.messages.last.text, 'Error: out of memory');
      expect(app.chat.isGenerating, false);

      app.ai.reply = null;
      await app.chat.sendMessage('Again');
      expect(app.ai.lastPrompt, isNot(contains('out of memory')));
    });

    test('explains what to do when there is no model', () async {
      final app = await startApp();
      app.ai.models = []; // the chosen model was uninstalled
      await app.settings.refreshModels();
      await app.chat.sendMessage('Hi');

      expect(app.chat.messages.last.text, contains('Start Ollama'));
    });

    test('stop works before the first word arrives', () async {
      final app = await startApp();
      app.ai.reply = StreamController();
      unawaited(app.chat.sendMessage('Hi'));
      await wait();
      expect(app.chat.isGenerating, true);

      app.chat.stopGeneration();
      expect(app.chat.isGenerating, false);
      expect(app.chat.messages.length, 1);
    });

    test('regenerate replaces the last reply', () async {
      final app = await startApp();
      await app.chat.sendMessage('Hi');
      app.ai.reply = StreamController()..add('Another answer');
      unawaited(app.ai.reply!.close());
      await app.chat.regenerateReply();

      expect(app.chat.messages.map((m) => m.text), ['Hi', 'Another answer']);
    });

    test('reply stays in its own chat when another one is opened', () async {
      final app = await startApp();
      await app.chat.sendMessage('First');
      final first = app.chat.currentChat.id;

      await app.chat.createNewChat();
      final second = app.chat.currentChat.id;
      app.ai.reply = StreamController();
      unawaited(app.chat.sendMessage('Second'));
      await wait();

      app.chat.switchChat(first);
      app.ai.reply!.add('For the second chat');
      await app.ai.reply!.close();
      await wait();

      expect(app.chat.messages.last.text, 'Hello!');
      app.chat.switchChat(second);
      expect(app.chat.messages.last.text, 'For the second chat');
    });

    test('deleting a chat stops its reply', () async {
      final app = await startApp();
      app.ai.reply = StreamController();
      unawaited(app.chat.sendMessage('Hi'));
      await wait();
      await app.chat.deleteChat(app.chat.currentChat.id);

      expect(app.chat.isGenerating, false);
      expect(app.chat.messages, isEmpty);
    });
  });

  group('memory', () {
    test('remembers facts in new chats and after a restart', () async {
      final app = await startApp();
      await app.chat.sendMessage('My name is Sam. How are you?');
      await app.chat.sendMessage('I like tea');
      await app.chat.sendMessage('I like chess');

      final restarted = await startApp(keepData: true);
      await restarted.chat.createNewChat();
      await restarted.chat.sendMessage('Who am I?');

      expect(restarted.ai.lastPrompt, contains('- Name: Sam\n'));
      expect(restarted.ai.lastPrompt, contains('- Likes: tea'));
      expect(restarted.ai.lastPrompt, contains('- Likes: chess'));
    });

    test('ignores sentences that are not facts, and can be cleared', () async {
      final app = await startApp();
      await app.chat.sendMessage('I am getting an error');
      expect(app.chat.memories, isEmpty);

      await app.chat.sendMessage('My name is Sam');
      await app.chat.clearMemories();
      expect((await startApp(keepData: true)).chat.memories, isEmpty);
    });
  });

  group('managing chats', () {
    test('New Chat opens an empty chat', () async {
      final app = await startApp();
      await app.chat.sendMessage('Hi');
      await app.chat.createNewChat();

      expect(app.chat.messages, isEmpty);
      expect(app.chat.totalChats, 2);
    });

    test('pinning moves a chat up but keeps the open chat open', () async {
      final app = await startApp();
      await app.chat.sendMessage('Old chat');
      final old = app.chat.currentChat.id;
      await app.chat.createNewChat();
      final open = app.chat.currentChat.id;
      await app.chat.togglePin(old);

      expect(app.chat.chats.first.id, old);
      expect(app.chat.currentChat.id, open);
    });

    test('rename, duplicate, search and delete', () async {
      final app = await startApp();
      await app.chat.sendMessage('Hi');
      final id = app.chat.currentChat.id;

      await app.chat.renameChat(id, 'Recipes');
      await app.chat.duplicateChat(id);
      expect(app.chat.currentChat.title, 'Recipes (Copy)');
      expect(app.chat.messages.length, 2);

      app.chat.searchChats('copy');
      expect(app.chat.filteredChats.length, 1);

      await app.chat.deleteChat(app.chat.currentChat.id);
      expect(app.chat.currentChat.id, id);

      await app.chat.clearAllChats();
      expect(app.chat.totalMessages, 0);
      expect(app.chat.estimatedStorage, endsWith('KB'));
    });
  });
}
