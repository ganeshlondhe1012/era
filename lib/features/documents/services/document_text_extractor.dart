import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

class DocumentTextExtractor {
  const DocumentTextExtractor();

  Future<String> extract({required String path}) async {
    final extension = path.split('.').last.toLowerCase();

    switch (extension) {
      case 'txt':
      case 'md':
        return _readTextFile(path);

      case 'pdf':
        // Reading a big PDF is slow, so do it in the background
        // to keep the window responsive.
        return Isolate.run(() => _readPdf(path));

      case 'docx':
        return _readDocx(path);

      default:
        throw UnsupportedError('Unsupported document type: $extension');
    }
  }

  static Future<String> _readPdf(String path) async {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception('PDF not found.');
    }

    final bytes = await file.readAsBytes();

    final document = PdfDocument(inputBytes: bytes);

    try {
      final extractor = PdfTextExtractor(document);

      final text = extractor.extractText();

      if (text.trim().isEmpty) {
        throw Exception('No readable text found in PDF.');
      }

      return text;
    } finally {
      document.dispose();
    }
  }

  /// A DOCX file is a zip archive. The text is inside word/document.xml.
  Future<String> _readDocx(String path) async {
    final archive = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    final content = archive.findFile('word/document.xml');

    if (content == null) {
      throw Exception('This is not a valid DOCX file.');
    }

    final xml = XmlDocument.parse(utf8.decode(content.readBytes()!));
    final text = StringBuffer();

    for (final element in xml.descendantElements) {
      switch (element.name.qualified) {
        case 'w:p': // new paragraph
        case 'w:br': // line break
          text.writeln();
        case 'w:tab':
          text.write('\t');
        case 'w:t':
          text.write(element.innerText);
      }
    }

    if (text.toString().trim().isEmpty) {
      throw Exception('No readable text found in DOCX.');
    }

    return text.toString().trim();
  }

  Future<String> _readTextFile(String path) async {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception('Document not found.');
    }

    return file.readAsString();
  }
}
