import 'dart:async';

import 'package:era/core/ai/providers/ai_provider.dart';
import 'package:era/features/ai/controllers/ai_settings_controller.dart';
import 'package:era/features/ai/models/ai_settings.dart';
import 'package:era/features/chat/controllers/chat_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for Ollama and remembers what it was asked.
class FakeAI implements AIProvider {
  List<String> models = ['phi3:mini', 'llama3'];
  List<Map<String, String>> lastMessages = [];
  AISettings? lastSettings;

  /// Set this to control the reply by hand. Otherwise it answers "Hello!".
  StreamController<String>? reply;

  String get lastPrompt =>
      lastMessages.map((message) => message['content']).join('\n');

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<String>> getInstalledModels() async => models;

  @override
  Stream<String> chat({
    required List<Map<String, String>> messages,
    required AISettings settings,
  }) {
    lastMessages = messages;
    lastSettings = settings;

    return reply?.stream ?? Stream.fromIterable(['Hel', 'lo!']);
  }
}

class TestApp {
  TestApp(this.ai, this.settings, this.chat);

  final FakeAI ai;
  final AISettingsController settings;
  final ChatController chat;
}

Future<TestApp> startApp({bool keepData = false}) async {
  if (!keepData) {
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
  }

  final ai = FakeAI();
  final settings = AISettingsController(provider: ai);
  await settings.initialize();

  final chat = ChatController(provider: ai, aiSettings: settings);
  await wait();

  return TestApp(ai, settings, chat);
}

/// Gives streams and saved data a moment to arrive.
Future<void> wait() => Future.delayed(const Duration(milliseconds: 20));
