import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/ask_documents_controller.dart';
import '../../ai/controllers/ai_settings_controller.dart';

class AskDocumentsScreen extends StatefulWidget {
  const AskDocumentsScreen({super.key});

  @override
  State<AskDocumentsScreen> createState() => _AskDocumentsScreenState();
}

class _AskDocumentsScreenState extends State<AskDocumentsScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final documents = context.read<AskDocumentsController>();
    final aiSettings = context.read<AISettingsController>();

    // Ollama may have been started after Era, so look for models again.
    if (aiSettings.settings.model.isEmpty) await aiSettings.refreshModels();

    await documents.ask(
      question: _controller.text,
      model: aiSettings.settings.model,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AskDocumentsController>();
    final result = controller.result;

    return Scaffold(
      appBar: AppBar(title: const Text('Ask Documents')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.topLeft,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      controller.error ??
                          result?.answer ??
                          'Ask a question about your imported documents.',
                    ),
                    if (result != null && result.sources.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Retrieved sources',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...result.sources.map(
                        (source) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${source.documentName} • chunk ${source.chunkIndex + 1} • score ${source.score.toStringAsFixed(3)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (controller.isSearching) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Ask about your documents...',
                    ),
                    onSubmitted: (_) => _ask(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: controller.isSearching ? null : _ask,
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
