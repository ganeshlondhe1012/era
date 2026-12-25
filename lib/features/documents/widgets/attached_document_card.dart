import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../ai/controllers/ai_settings_controller.dart';
import '../../chat/services/prompt_builder.dart';
import '../models/document_attachment.dart';

class AttachedDocumentCard extends StatelessWidget {
  const AttachedDocumentCard({
    super.key,
    required this.document,
    required this.onRemove,
  });

  final DocumentAttachment document;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final limit = PromptBuilder.maxDocumentCharacters(
      context.watch<AISettingsController>().settings.contextLength,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.description_outlined, size: 32),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    document.characterCount > limit
                        ? 'Long document: only the first $limit of '
                              '${document.characterCount} characters are used. '
                              'Raise Context Length in Settings to use more.'
                        : '${document.characterCount} characters',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),

            IconButton(
              tooltip: "Remove document",
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
