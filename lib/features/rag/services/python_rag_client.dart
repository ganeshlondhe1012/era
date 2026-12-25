import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/rag_query_result.dart';

/// Talks to the local Python RAG service (see the python_rag folder).
class PythonRagClient {
  PythonRagClient({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = 'http://127.0.0.1:8787';

  final http.Client _client;

  /// Uploads a file and returns the id the service gave it.
  Future<String> uploadDocument(String path) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/documents/upload'),
    );
    request.files.add(await http.MultipartFile.fromPath('file', path));

    // Large documents take a while to embed.
    final json = await _send(request, const Duration(minutes: 30));

    return json['id'] as String;
  }

  /// Total number of text chunks in the search index.
  Future<int> countChunks() async {
    final request = http.Request('GET', Uri.parse('$_baseUrl/documents'));
    final documents = await _send(request, const Duration(seconds: 10)) as List;

    var total = 0;
    for (final document in documents) {
      total += document['chunk_count'] as int;
    }
    return total;
  }

  Future<void> deleteDocument(String id) async {
    final request = http.Request(
      'DELETE',
      Uri.parse('$_baseUrl/documents/$id'),
    );

    await _send(request, const Duration(seconds: 10), allowNotFound: true);
  }

  Future<RagQueryResult> query({
    required String question,
    required String model,
  }) async {
    final request = http.Request('POST', Uri.parse('$_baseUrl/rag/query'));

    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode({'question': question, 'model': model});

    final json = await _send(request, const Duration(minutes: 10));

    return RagQueryResult(
      answer: json['answer'] as String,
      sources: [
        for (final source in json['sources'] as List)
          RagSource(
            documentName: source['document_name'] as String,
            chunkIndex: source['chunk_index'] as int,
            score: (source['score'] as num).toDouble(),
          ),
      ],
    );
  }

  /// Sends the request and returns the decoded JSON,
  /// or throws an error the user can understand.
  Future<dynamic> _send(
    http.BaseRequest request,
    Duration timeout, {
    bool allowNotFound = false,
  }) async {
    final http.Response response;

    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on SocketException {
      throw Exception(_notRunning);
    } on http.ClientException {
      throw Exception(_notRunning);
    }

    final body = utf8.decode(response.bodyBytes);

    if (response.statusCode == 200 ||
        (response.statusCode == 404 && allowNotFound)) {
      return jsonDecode(body);
    }

    throw Exception(_errorDetail(body));
  }

  static const _notRunning =
      'The document service is not running. '
      'Start python_rag/start_rag_service.bat and try again.';

  /// The service explains errors as `{"detail": "..."}`.
  String _errorDetail(String body) {
    try {
      return jsonDecode(body)['detail'].toString();
    } catch (_) {
      return body;
    }
  }

  void dispose() => _client.close();
}
