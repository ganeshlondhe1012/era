/// AI engines shown in the settings. Only Ollama works today,
/// the others are planned and can't be selected yet.
enum AIEngine {
  ollama('ollama', 'Ollama', isOffline: true),
  lmStudio('lmstudio', 'LM Studio', isOffline: true),
  llamaCpp('llamacpp', 'llama.cpp', isOffline: true),
  openAI('openai', 'OpenAI', isOffline: false),
  gemini('gemini', 'Google Gemini', isOffline: false),
  claude('claude', 'Anthropic Claude', isOffline: false);

  const AIEngine(this.id, this.displayName, {required this.isOffline});

  final String id;
  final String displayName;
  final bool isOffline;

  bool get isSupported => this == AIEngine.ollama;

  static AIEngine fromId(String? id) {
    return AIEngine.values.firstWhere(
      (engine) => engine.id == id && engine.isSupported,
      orElse: () => AIEngine.ollama,
    );
  }
}
