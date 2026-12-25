import '../../../features/ai/models/ai_settings.dart';

/// What Era needs from any AI engine.
///
/// Ollama is the only one today. To add another engine, implement this class.
abstract class AIProvider {
  Future<bool> isAvailable();

  /// Names of the installed chat models.
  Future<List<String>> getInstalledModels();

  /// Sends the conversation to the model and returns the reply piece by piece.
  ///
  /// Each message is a map like `{'role': 'user', 'content': 'Hello'}`.
  Stream<String> chat({
    required List<Map<String, String>> messages,
    required AISettings settings,
  });
}
