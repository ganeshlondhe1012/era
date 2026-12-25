import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/chat.dart';

class ChatExportService {
  const ChatExportService();

  /// Saves the chat as a Markdown file in the user's documents folder.
  Future<File> exportMarkdown(Chat chat) async {
    final directory = await getApplicationDocumentsDirectory();

    var name = chat.title.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '_').trim();
    if (name.length > 60) name = name.substring(0, 60).trim();

    // The id keeps chats with the same title from overwriting each other.
    final file = File('${directory.path}/${name}_${chat.id}.md');

    final buffer = StringBuffer()
      ..writeln('# ${chat.title}\n')
      ..writeln('Created: ${chat.createdAt}\n')
      ..writeln('---\n');

    for (final message in chat.messages) {
      buffer
        ..writeln(message.isUser ? '## You\n' : '## Era\n')
        ..writeln('${message.text}\n');
    }

    return file.writeAsString(buffer.toString());
  }
}
