import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../features/ai/controllers/ai_settings_controller.dart';
import '../features/chat/controllers/chat_controller.dart';
import '../features/chat/screens/home_screen.dart';
import '../features/chat/services/ollama_service.dart';
import '../features/documents/controllers/attachment_controller.dart';
import '../features/rag/controllers/ask_documents_controller.dart';
import '../features/rag/controllers/document_controller.dart';
import '../features/rag/services/python_rag_client.dart';
import '../features/settings/controllers/settings_controller.dart';
import '../features/settings/models/app_settings.dart';

class EraApp extends StatelessWidget {
  const EraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services
        Provider(
          create: (_) => OllamaService(),
          dispose: (_, service) => service.dispose(),
        ),
        Provider(
          create: (_) => PythonRagClient(),
          dispose: (_, client) => client.dispose(),
        ),

        // Settings
        ChangeNotifierProvider(
          create: (_) => SettingsController()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              AISettingsController(provider: context.read<OllamaService>())
                ..initialize(),
        ),

        // Chat
        ChangeNotifierProvider(create: (_) => AttachmentController()),
        ChangeNotifierProvider(
          create: (context) => ChatController(
            provider: context.read<OllamaService>(),
            aiSettings: context.read<AISettingsController>(),
          ),
        ),

        // Document library
        ChangeNotifierProvider(
          create: (context) =>
              DocumentController(client: context.read<PythonRagClient>())
                ..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              AskDocumentsController(client: context.read<PythonRagClient>()),
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, controller, _) {
          final useSystemTheme = controller.themeMode == AppThemeMode.system;

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Era',
            theme: useSystemTheme
                ? AppTheme.light()
                : AppTheme.fromSettings(controller.settings),
            darkTheme: useSystemTheme ? AppTheme.dark() : null,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
