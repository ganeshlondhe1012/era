import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ai/controllers/ai_settings_controller.dart';
import '../../ai/models/ai_engine.dart';

class ProviderDropdown extends StatelessWidget {
  const ProviderDropdown({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AISettingsController>(
      builder: (context, controller, _) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.smart_toy_outlined),

            title: const Text('AI Provider'),

            subtitle: const Text('Select the inference engine'),

            trailing: DropdownButton<AIEngine>(
              value: controller.settings.engine,

              underline: const SizedBox(),

              onChanged: (engine) {
                if (engine == null) return;

                controller.setEngine(engine);
              },

              items: AIEngine.values.map((engine) {
                return DropdownMenuItem(
                  value: engine,
                  enabled: engine.isSupported,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        engine.isOffline ? Icons.computer : Icons.cloud,
                        size: 18,
                      ),

                      const SizedBox(width: 8),

                      Text(
                        engine.isSupported
                            ? engine.displayName
                            : '${engine.displayName} (planned)',
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
