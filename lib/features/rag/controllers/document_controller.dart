import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/document.dart';
import '../repository/local_document_repository.dart';
import '../services/file_picker_service.dart';
import '../services/python_rag_client.dart';

/// Manages the document library.
///
/// The Python service keeps the searchable text. Era only remembers the
/// name and path of each imported file so it can list them.
class DocumentController extends ChangeNotifier {
  DocumentController({
    required this._client,
    this._filePicker = const FilePickerService(),
  });

  final PythonRagClient _client;
  final FilePickerService _filePicker;
  final LocalDocumentRepository _repository = LocalDocumentRepository();

  List<Document> _documents = [];
  int _indexedChunks = 0;
  bool _isImporting = false;

  List<Document> get documents => List.unmodifiable(_documents);

  int get indexedChunks => _indexedChunks;

  bool get isImporting => _isImporting;

  Future<void> initialize() async {
    _documents = await _repository.loadDocuments();
    await refresh();
  }

  /// Asks the Python service how much text is indexed.
  Future<void> refresh() async {
    try {
      _indexedChunks = await _client.countChunks();
    } catch (_) {
      // The service is not running yet. Importing or asking will say so.
      _indexedChunks = 0;
    }

    notifyListeners();
  }

  /// Returns false if the user closed the file picker without a choice.
  Future<bool> importDocument() async {
    if (_isImporting) return false;

    _isImporting = true;
    notifyListeners();

    try {
      final path = await _filePicker.pickDocument();
      if (path == null) return false;

      final file = File(path);

      final document = Document(
        id: await _client.uploadDocument(path),
        name: file.uri.pathSegments.last,
        path: path,
        size: await file.length(),
        createdAt: DateTime.now(),
      );

      // The id depends on the file content, so an edited file gets a new id.
      // Remove its old version, or old text would still show up in answers.
      final oldVersions = _documents
          .where((old) => old.path == path && old.id != document.id)
          .toList();

      for (final old in oldVersions) {
        await _client.deleteDocument(old.id);
      }

      _documents.removeWhere(
        (old) => old.path == path || old.id == document.id,
      );
      _documents.add(document);

      await _repository.saveDocuments(_documents);
      await refresh();

      return true;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<void> deleteDocument(String id) async {
    await _client.deleteDocument(id);

    _documents.removeWhere((document) => document.id == id);

    await _repository.saveDocuments(_documents);
    await refresh();
  }
}
