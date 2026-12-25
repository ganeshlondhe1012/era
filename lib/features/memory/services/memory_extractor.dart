import '../models/memory.dart';

/// Finds simple facts about the user in a message, such as "My name is Sam".
class MemoryExtractor {
  const MemoryExtractor();

  // Each pattern captures the text up to the end of the sentence.
  static final _patterns = {
    'Name': RegExp(r'^my name is ([^.,!?\n]+)', caseSensitive: false),
    'About': RegExp(r'^i am (an? [^.,!?\n]+)', caseSensitive: false),
    'Likes': RegExp(r'^i like ([^.!?\n]+)', caseSensitive: false),
    'Favorite language': RegExp(
      r'^my favorite language is ([^,!?\n]+)',
      caseSensitive: false,
    ),
  };

  List<Memory> extract(String prompt) {
    final now = DateTime.now();
    final memories = <Memory>[];

    _patterns.forEach((key, pattern) {
      final value = pattern.firstMatch(prompt.trim())?.group(1)?.trim();

      if (value != null && value.isNotEmpty) {
        memories.add(
          Memory(
            id: now.microsecondsSinceEpoch.toString(),
            key: key,
            value: value,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });

    return memories;
  }
}
