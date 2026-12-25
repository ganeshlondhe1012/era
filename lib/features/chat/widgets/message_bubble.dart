import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../documents/controllers/attachment_controller.dart';
import '../controllers/chat_controller.dart';
import '../models/message.dart';

import 'message_actions.dart';
import 'message/markdown_message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.canRegenerate = false,
  });

  final Message message;
  final bool canRegenerate;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    final theme = Theme.of(context);

    final bubbleColor = isUser
        ? const Color(0xFF2563EB)
        : theme.colorScheme.surfaceContainerHighest;

    return Padding(
      padding: EdgeInsets.only(
        left: isUser ? 64 : 16,
        right: isUser ? 16 : 64,
        top: 6,
        bottom: 6,
      ),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 20,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
              ),
            ),
            const SizedBox(width: 12),
          ],

          Flexible(
            child: Material(
              elevation: 0.5,
              borderRadius: BorderRadius.circular(20),
              color: bubbleColor,
              child: Container(
                constraints: BoxConstraints(maxWidth: 620),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarkdownMessage(
                      text: message.text,
                      color: isUser ? Colors.white : null,
                    ),
                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        _formatTime(message.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: isUser
                              ? Colors.white70
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),

                    if (!isUser) ...[
                      const SizedBox(height: 12),
                      MessageActions(
                        text: message.text,
                        onRegenerate: canRegenerate
                            ? () => context
                                  .read<ChatController>()
                                  .regenerateReply(
                                    document: context
                                        .read<AttachmentController>()
                                        .attachment,
                                  )
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 20,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');

    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }
}
