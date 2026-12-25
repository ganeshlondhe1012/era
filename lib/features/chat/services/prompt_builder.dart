import '../../documents/models/document_attachment.dart';
import '../../memory/models/memory.dart';
import '../models/message.dart';
import 'system_prompt.dart';

/// Builds the list of messages that is sent to the model.
class PromptBuilder {
  const PromptBuilder();

  /// How much of an attached document fits in the prompt.
  ///
  /// One token is about 4 characters, so this lets the document use
  /// around half of the context and leaves the rest for the chat.
  static int maxDocumentCharacters(int contextLength) => contextLength * 2;

  List<Map<String, String>> build({
    required List<Message> history,
    required List<Memory> memories,
    required int contextLength,
    DocumentAttachment? document,
  }) {
    return [
      {'role': 'system', 'content': _system(memories, document, contextLength)},
      for (final message in _recentMessages(history, contextLength))
        {
          'role': message.isUser ? 'user' : 'assistant',
          'content': message.text,
        },
    ];
  }

  String _system(
    List<Memory> memories,
    DocumentAttachment? document,
    int contextLength,
  ) {
    final buffer = StringBuffer(SystemPrompt.defaultPrompt);

    if (memories.isNotEmpty) {
      buffer.writeln('\nWhat you know about the user:');
      for (final memory in memories) {
        buffer.writeln('- ${memory.key}: ${memory.value}');
      }
    }

    if (document != null) {
      final limit = maxDocumentCharacters(contextLength);
      final text = document.text.length > limit
          ? document.text.substring(0, limit)
          : document.text;

      buffer.writeln('\nThe user attached the document "${document.name}":');
      buffer.writeln(text);
    }

    return buffer.toString();
  }

  /// Keeps the newest messages that fit in about a quarter of the context.
  /// The latest message is always kept.
  List<Message> _recentMessages(List<Message> history, int contextLength) {
    final recent = <Message>[];
    var characters = 0;

    for (final message in history.reversed) {
      if (message.isError) continue;

      characters += message.text.length;
      if (recent.isNotEmpty && characters > contextLength) break;

      recent.insert(0, message);
    }

    return recent;
  }
}
