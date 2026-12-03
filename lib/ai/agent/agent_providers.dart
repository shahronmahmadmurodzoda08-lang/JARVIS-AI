import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jarvis_ai/ai/agent/jarvis_agent.dart';
import 'package:jarvis_ai/ai/intent/local_intent_parser.dart';
import 'package:jarvis_ai/ai/memory/local_memory_store.dart';
import 'package:jarvis_ai/ai/provider/ai_provider.dart';
import 'package:jarvis_ai/ai/provider/backend_ai_provider.dart';
import 'package:jarvis_ai/ai/provider/ollama_ai_provider.dart';
import 'package:jarvis_ai/ai/tools/jarvis_tool.dart';
import 'package:jarvis_ai/ai/tools/memory_tools.dart';
import 'package:jarvis_ai/ai/tools/settings_tools.dart';
import 'package:jarvis_ai/android_tools/platform_bridge.dart';
import 'package:jarvis_ai/android_tools/tools/get_battery_status_tool.dart';
import 'package:jarvis_ai/android_tools/tools/get_device_info_tool.dart';
import 'package:jarvis_ai/android_tools/tools/get_network_status_tool.dart';
import 'package:jarvis_ai/android_tools/tools/get_volume_tool.dart';
import 'package:jarvis_ai/android_tools/tools/open_application_settings_tool.dart';
import 'package:jarvis_ai/android_tools/tools/open_application_tool.dart';
import 'package:jarvis_ai/android_tools/tools/open_system_settings_tool.dart';
import 'package:jarvis_ai/android_tools/tools/set_volume_tool.dart';
import 'package:jarvis_ai/features/settings/application/settings_gateway.dart';
import 'package:jarvis_ai/security/safety_filter.dart';

final localMemoryProvider =
    Provider<LocalMemoryStore>((ref) => LocalMemoryStore());

/// Injectable provider: production uses local Ollama; tests can use a fake/offline provider.
final aiProviderProvider = Provider<AiProvider>((ref) {
  final backendUrl = const String.fromEnvironment(
    'JARVIS_BACKEND_URL',
    defaultValue: 'https://jarvis-ai-api-cpge.onrender.com',
  );
  if (backendUrl.isNotEmpty) {
    return BackendAiProvider(
      baseUrl: backendUrl,
      memory: ref.watch(localMemoryProvider),
    );
  }
  // Development fallback only. On Android, localhost refers to the phone.
  return OllamaAiProvider(memory: ref.watch(localMemoryProvider));
});

final agentProvider = Provider<JarvisAgent>((ref) {
  final settings = ref.watch(settingsGatewayProvider);
  final bridge = ref.watch(platformBridgeProvider);
  final memory = ref.watch(localMemoryProvider);

  return JarvisAgent(
    safetyFilter: const KeywordSafetyFilter(),
    parser: const LocalIntentParser(),
    tools: ToolRegistry([
      ChangeThemeTool(settings),
      ChangeVoiceTool(settings),
      ChangeLanguageTool(settings),
      ChangeSpeechSpeedTool(settings),
      GetBatteryStatusTool(bridge),
      SetVolumeTool(bridge),
      GetVolumeTool(bridge),
      GetDeviceInfoTool(bridge),
      GetNetworkStatusTool(bridge),
      OpenSystemSettingsTool(bridge),
      OpenApplicationSettingsTool(bridge),
      OpenApplicationTool(bridge),
      RememberNoteTool(memory),
    ]),
    permissions: const NoPermissionsGate(),
    aiProvider: ref.watch(aiProviderProvider),
  );
});
