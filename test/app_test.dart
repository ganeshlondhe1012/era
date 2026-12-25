import 'package:era/app/app.dart';
import 'package:era/core/theme/app_theme.dart';
import 'package:era/features/chat/widgets/message/code_block.dart';
import 'package:era/features/chat/widgets/message/markdown_message.dart';
import 'package:era/features/settings/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const EraApp());
    await tester.pumpAndSettle();
  }

  // These tests also fail if any screen throws a layout error.

  testWidgets('starts with the chat box, and Enter sends', (tester) async {
    await openApp(tester);
    expect(find.text('Welcome to Era'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Hello there');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    // In the chat list and in the chat itself.
    expect(find.textContaining('Hello there'), findsNWidgets(2));

    // There is no Ollama in tests, so the app must explain that.
    expect(find.textContaining('Start Ollama'), findsOneWidget);
  });

  testWidgets('every screen opens', (tester) async {
    await openApp(tester);

    for (final screen in ['Documents', 'Ask Documents', 'Settings']) {
      await tester.tap(find.text(screen));
      await tester.pumpAndSettle();
      if (screen == 'Settings') {
        await tester.tap(find.text('AI'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chat'));
        await tester.pumpAndSettle();
        expect(find.text('Saved Memory'), findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('only code blocks get a code box', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MarkdownMessage(
            text: 'Use `print` like this:\n\n```dart\nprint(1);\n```',
          ),
        ),
      ),
    );

    final block = tester.widget<CodeBlock>(find.byType(CodeBlock));
    expect(block.code, 'print(1);');
    expect(block.language, 'dart');
  });

  test('every theme looks different', () {
    final looks = {
      for (final mode in AppThemeMode.values)
        if (mode != AppThemeMode.system)
          AppTheme.fromSettings(
            AppSettings(themeMode: mode, accentColor: 0xFFE91E63),
          ).colorScheme,
    };
    expect(looks.length, AppThemeMode.values.length - 1);
  });
}
