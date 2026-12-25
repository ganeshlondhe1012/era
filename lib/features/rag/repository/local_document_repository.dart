import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/document.dart';

class LocalDocumentRepository {
  static const String _storageKey = 'era_documents';

  Future<List<Document>> loadDocuments() async {
    final prefs = await SharedPreferences.getInstance();

    final json = prefs.getString(_storageKey);

    if (json == null || json.isEmpty) {
      return [];
    }

    final List<dynamic> decoded = jsonDecode(json);

    return decoded
        .cast<Map<String, dynamic>>()
        .map(
          (e) => Document(
            id: e['id'] as String,
            name: e['name'] as String,
            path: e['path'] as String,
            size: e['size'] as int,
            createdAt: DateTime.parse(e['createdAt'] as String),
          ),
        )
        .toList();
  }

  Future<void> saveDocuments(List<Document> documents) async {
    final prefs = await SharedPreferences.getInstance();

    final json = documents
        .map(
          (d) => {
            'id': d.id,
            'name': d.name,
            'path': d.path,
            'size': d.size,
            'createdAt': d.createdAt.toIso8601String(),
          },
        )
        .toList();

    await prefs.setString(_storageKey, jsonEncode(json));
  }
}
