import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

import 'code_block.dart';

class MarkdownMessage extends StatelessWidget {
  const MarkdownMessage({super.key, required this.text, this.color});

  final String text;

  /// Text color. Uses the theme color when not given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return MarkdownBody(
      data: text,
      selectable: true,
      softLineBreak: true,

      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: TextStyle(fontSize: 15, height: 1.6, color: color),

        code: const TextStyle(fontFamily: 'Consolas', fontSize: 14),

        h1: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),

        h2: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),

        h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),

      builders: {'pre': _CodeBlockBuilder()},
    );
  }
}

/// Draws ``` code blocks. Inline `code` keeps the normal text style.
class _CodeBlockBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final code = element.children?.first;

    final language = code is md.Element
        ? code.attributes['class']?.replaceFirst('language-', '')
        : null;

    return CodeBlock(code: element.textContent.trimRight(), language: language);
  }
}
