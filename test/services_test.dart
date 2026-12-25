import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:era/features/ai/models/ai_settings.dart';
import 'package:era/features/chat/models/chat.dart';
import 'package:era/features/chat/models/message.dart';
import 'package:era/features/chat/services/chat_export_service.dart';
import 'package:era/features/chat/services/ollama_service.dart';
import 'package:era/features/documents/services/document_text_extractor.dart';
import 'package:era/features/rag/controllers/ask_documents_controller.dart';
import 'package:era/features/rag/controllers/document_controller.dart';
import 'package:era/features/rag/services/file_picker_service.dart';
import 'package:era/features/rag/services/python_rag_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class FakePicker extends FilePickerService {
  FakePicker(this.path);

  String? path;

  @override
  Future<String?> pickDocument() async => path;
}

/// Answers like the Python service: the id depends on the file content.
class FakeRagServer {
  final Map<String, int> chunks = {};

  late final client = PythonRagClient(client: MockClient(_answer));

  Future<http.Response> _answer(http.Request request) async {
    if (request.method == 'POST') {
      final id = request.body.contains('version two') ? 'two' : 'one';
      chunks[id] = 3;
      return http.Response('{"id": "$id"}', 200);
    }
    if (request.method == 'DELETE') {
      chunks.remove(request.url.pathSegments.last);
      return http.Response('{}', 200);
    }
    final list = [
      for (final count in chunks.values) {'chunk_count': count},
    ];
    return http.Response(jsonEncode(list), 200);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('era_test');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  group('Ollama', () {
    test('sends the settings and joins the streamed text', () async {
      late Map<String, dynamic> body;
      final service = OllamaService(
        client: MockClient((request) async {
          body = jsonDecode(request.body);
          return http.Response(
            '{"message":{"content":"Hel"}}\n'
            '{"message":{"content":"lo"},"done":true}\n',
            200,
          );
        }),
      );

      final settings = AISettings.defaults.copyWith(
        model: 'phi3',
        temperature: 0.2,
        contextLength: 8192,
        streaming: false,
      );
      final reply = await service.chat(messages: [], settings: settings).join();

      expect(reply, 'Hello');
      expect(body['model'], 'phi3');
      expect(body['stream'], false);
      expect(body['options']['temperature'], 0.2);
      expect(body['options']['num_ctx'], 8192);
    });

    test('hides embedding models', () async {
      final service = OllamaService(
        client: MockClient(
          (_) async => http.Response(
            '{"models":[{"name":"nomic-embed-text"},{"name":"phi3"}]}',
            200,
          ),
        ),
      );
      expect(await service.getInstalledModels(), ['phi3']);
    });
  });

  group('attached documents', () {
    const extractor = DocumentTextExtractor();

    test('reads DOCX', () async {
      const xml =
          '<w:document xmlns:w="x"><w:body>'
          '<w:p><w:r><w:t>Hello</w:t></w:r><w:r><w:t> Word</w:t></w:r></w:p>'
          '<w:p><w:r><w:t>Café</w:t></w:r></w:p>'
          '</w:body></w:document>';
      final zip = Archive()
        ..addFile(ArchiveFile.bytes('word/document.xml', utf8.encode(xml)));
      final file = File('${folder.path}/a.docx')
        ..writeAsBytesSync(ZipEncoder().encodeBytes(zip));

      expect(await extractor.extract(path: file.path), 'Hello Word\nCafé');
    });

    test('reads PDF', () async {
      final pdf = PdfDocument();
      pdf.pages.add().graphics.drawString(
        'Hello PDF',
        PdfStandardFont(PdfFontFamily.helvetica, 12),
      );
      final file = File('${folder.path}/a.pdf')
        ..writeAsBytesSync(pdf.saveSync());

      expect(await extractor.extract(path: file.path), contains('Hello PDF'));
    });
  });

  group('document library', () {
    test('importing an edited file removes its old version', () async {
      final server = FakeRagServer();
      final file = File('${folder.path}/notes.txt')
        ..writeAsStringSync('version one');
      final controller = DocumentController(
        client: server.client,
        filePicker: FakePicker(file.path),
      );
      await controller.initialize();

      expect(await controller.importDocument(), true);
      expect(await controller.importDocument(), true);
      expect(controller.indexedChunks, 3);

      file.writeAsStringSync('version two');
      await controller.importDocument();
      expect(server.chunks.keys, ['two']);
      expect(controller.documents.length, 1);

      await controller.deleteDocument('two');
      expect(server.chunks, isEmpty);
      expect(controller.documents, isEmpty);
    });

    test('closing the file picker imports nothing', () async {
      final controller = DocumentController(
        client: FakeRagServer().client,
        filePicker: FakePicker(null),
      );
      expect(await controller.importDocument(), false);
    });

    test('says so when the Python service is not running', () async {
      final controller = AskDocumentsController(
        client: PythonRagClient(
          client: MockClient((_) => throw http.ClientException('refused')),
        ),
      );
      await controller.ask(question: 'Hi', model: 'phi3');
      expect(controller.error, contains('not running'));
    });
  });

  test('exporting two chats with the same title makes two files', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => folder.path,
        );

    for (final id in ['1', '2']) {
      final now = DateTime.now();
      final file = await const ChatExportService().exportMarkdown(
        Chat(
          id: id,
          title: 'What is 1/2?',
          createdAt: now,
          messages: [
            Message(id: '1', text: 'Hi', isUser: true, createdAt: now),
          ],
        ),
      );
      expect(file.readAsStringSync(), contains('## You\n\nHi'));
    }

    expect(folder.listSync().length, 2);
  });
}
