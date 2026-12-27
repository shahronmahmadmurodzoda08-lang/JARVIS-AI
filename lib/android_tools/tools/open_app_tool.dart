import 'package:jarvis_ai/ai/tools/jarvis_tool.dart';
import 'package:jarvis_ai/android_tools/bridge_tool.dart';
import 'package:jarvis_ai/android_tools/platform_bridge.dart';

class OpenAppTool extends BridgeTool {
  const OpenAppTool(super.bridge);

  @override
  String get name => 'openApp';

  @override
  String get description => 'Барномаи иҷозатдодашударо мекушояд.';

  @override
  Future<ToolResult> run(Map<String, Object?> args) async {
    final app = args['app'];
    const allowed = {'whatsapp', 'telegram', 'instagram', 'chrome', 'youtube', 'gmail', 'settings'};
    if (app is! String || !allowed.contains(app)) {
      return const ToolResult.failure('Ин барнома дар рӯйхати иҷозатдодашуда нест.');
    }
    await bridge.call('openApp', {'app': app});
    return ToolResult.success('Барномаи $app кушода шуд.');
  }
}
