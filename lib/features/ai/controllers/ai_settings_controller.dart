import 'package:flutter/foundation.dart';

import '../../../core/ai/providers/ai_provider.dart';
import '../models/ai_engine.dart';
import '../models/ai_settings.dart';
import '../services/ai_settings_service.dart';

/// Holds the AI settings. Chat and Ask Documents both read them from here.
class AISettingsController extends ChangeNotifier {
  AISettingsController({required this._provider});

  final AIProvider _provider;
  final AISettingsService _settingsService = AISettingsService.instance;

  AISettings _settings = AISettings.defaults;
  bool _providerAvailable = false;
  List<String> _availableModels = [];

  AISettings get settings => _settings;

  bool get providerAvailable => _providerAvailable;

  List<String> get availableModels => _availableModels;

  Future<void> initialize() async {
    _settings = await _settingsService.loadSettings();
    await refreshModels();
  }

  Future<void> refreshModels() async {
    try {
      _availableModels = await _provider.getInstalledModels();
      _providerAvailable = true;
    } catch (_) {
      _availableModels = [];
      _providerAvailable = false;
    }

    // Pick a model if none is chosen yet or the chosen one was uninstalled.
    if (_providerAvailable && !_availableModels.contains(_settings.model)) {
      _settings = _settings.copyWith(
        model: _availableModels.isEmpty ? '' : _availableModels.first,
      );
    }

    notifyListeners();
  }

  Future<void> setEngine(AIEngine engine) =>
      _update(_settings.copyWith(engine: engine));

  Future<void> setModel(String model) =>
      _update(_settings.copyWith(model: model));

  Future<void> setTemperature(double value) =>
      _update(_settings.copyWith(temperature: value));

  Future<void> setStreaming(bool enabled) =>
      _update(_settings.copyWith(streaming: enabled));

  Future<void> setContextLength(int length) =>
      _update(_settings.copyWith(contextLength: length));

  Future<void> _update(AISettings settings) async {
    _settings = settings;
    notifyListeners();

    await _settingsService.saveSettings(settings);
  }
}
