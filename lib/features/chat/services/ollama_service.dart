import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/ai/providers/ai_provider.dart';
import '../../ai/models/ai_settings.dart';

/// Talks to the Ollama server running on this computer.
class OllamaService implements AIProvider {
  OllamaService({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = 'http://127.0.0.1:11434';

  final http.Client _client;

  @override
  Future<bool> isAvailable() async {
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/api/tags'))
          .timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<String>> getInstalledModels() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/api/tags'))
        .timeout(const Duration(seconds: 5));

    if (response.statusCode != 200) {
      throw Exception('Unable to fetch installed models.');
    }

    final json = jsonDecode(utf8.decode(response.bodyBytes));
    final models = json['models'] as List? ?? [];

    // Embedding models (like nomic-embed-text) can't chat, so skip them.
    return models
        .map((model) => model['name'] as String)
        .where((name) => !name.contains('embed'))
        .toList();
  }

  @override
  Stream<String> chat({
    required List<Map<String, String>> messages,
    required AISettings settings,
  }) async* {
    final request = http.Request('POST', Uri.parse('$_baseUrl/api/chat'));

    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode({
      'model': settings.model,
      'messages': messages,
      'stream': settings.streaming,
      'keep_alive': '${settings.keepAliveMinutes}m',
      'options': {
        'temperature': settings.temperature,
        'top_p': settings.topP,
        'num_ctx': settings.contextLength,
      },
    });

    // Loading a big model for the first time can take a few minutes.
    final response = await _client
        .send(request)
        .timeout(const Duration(minutes: 10));

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw Exception('Ollama error (${response.statusCode}): $body');
    }

    // Ollama sends one JSON object per line. With streaming turned off
    // it sends a single line that holds the whole reply.
    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (line.trim().isEmpty) continue;

      final json = jsonDecode(line);

      if (json['error'] != null) {
        throw Exception('Ollama error: ${json['error']}');
      }

      final text = json['message']?['content'] as String? ?? '';
      if (text.isNotEmpty) yield text;

      if (json['done'] == true) break;
    }
  }

  void dispose() => _client.close();
}
