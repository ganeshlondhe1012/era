import 'ai_engine.dart';

class AISettings {
  const AISettings({
    required this.engine,
    required this.model,
    required this.temperature,
    required this.topP,
    required this.contextLength,
    required this.streaming,
    required this.keepAliveMinutes,
  });

  final AIEngine engine;

  final String model;

  final double temperature;

  final double topP;

  final int contextLength;

  final bool streaming;

  final int keepAliveMinutes;

  static const defaults = AISettings(
    engine: AIEngine.ollama,
    model: '',
    temperature: 0.7,
    topP: 0.9,
    contextLength: 4096,
    streaming: true,
    keepAliveMinutes: 5,
  );

  AISettings copyWith({
    AIEngine? engine,
    String? model,
    double? temperature,
    double? topP,
    int? contextLength,
    bool? streaming,
    int? keepAliveMinutes,
  }) {
    return AISettings(
      engine: engine ?? this.engine,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      contextLength: contextLength ?? this.contextLength,
      streaming: streaming ?? this.streaming,
      keepAliveMinutes: keepAliveMinutes ?? this.keepAliveMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'provider': engine.id,
      'model': model,
      'temperature': temperature,
      'topP': topP,
      'contextLength': contextLength,
      'streaming': streaming,
      'keepAliveMinutes': keepAliveMinutes,
    };
  }

  factory AISettings.fromJson(Map<String, dynamic> json) {
    return AISettings(
      engine: AIEngine.fromId(json['provider']?.toString()),
      model: json['model']?.toString() ?? '',
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.7,
      topP: (json['topP'] as num?)?.toDouble() ?? 0.9,
      contextLength: (json['contextLength'] as num?)?.toInt() ?? 4096,
      streaming: json['streaming'] as bool? ?? true,
      keepAliveMinutes: (json['keepAliveMinutes'] as num?)?.toInt() ?? 5,
    );
  }
}
