import 'package:flutter/foundation.dart';

import '../models/document_attachment.dart';

/// Holds the document attached to the chat box.
/// It is sent along with every message until the user removes it.
class AttachmentController extends ChangeNotifier {
  DocumentAttachment? _attachment;

  DocumentAttachment? get attachment => _attachment;

  bool get hasAttachment => _attachment != null;

  void attach(DocumentAttachment attachment) {
    _attachment = attachment;
    notifyListeners();
  }

  void remove() {
    _attachment = null;
    notifyListeners();
  }
}
