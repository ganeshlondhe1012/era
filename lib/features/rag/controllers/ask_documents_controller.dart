import 'package:flutter/foundation.dart';

import '../models/rag_query_result.dart';
import '../services/python_rag_client.dart';

/// Sends questions about the imported documents to the Python service.
class AskDocumentsController extends ChangeNotifier {
  AskDocumentsController({required this._client});

  final PythonRagClient _client;

  bool _isSearching = false;
  RagQueryResult? _result;
  String? _error;

  bool get isSearching => _isSearching;

  RagQueryResult? get result => _result;

  String? get error => _error;

  Future<void> ask({required String question, required String model}) async {
    if (question.trim().isEmpty || _isSearching) return;

    _isSearching = true;
    _result = null;
    _error = null;
    notifyListeners();

    try {
      if (model.isEmpty) {
        throw Exception(
          'No chat model found. Start Ollama and run: ollama pull phi3:mini',
        );
      }

      _result = await _client.query(question: question.trim(), model: model);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }

    _isSearching = false;
    notifyListeners();
  }
}
