import 'package:jarvis_ai/ai/tools/jarvis_tool.dart';
import 'package:jarvis_ai/android_tools/bridge_tool.dart';
import 'package:jarvis_ai/core/constants/app_strings.dart';

/// Opens a small allow-list of common apps without broad package visibility.
class OpenApplicationTool extends BridgeTool {
  const OpenApplicationTool(super.bridge);

  @override
  String get name => 'openApplication';

  @override
  String get description => 'Telegram, WhatsApp, YouTube, Chrome ё Instagram-ро мекушояд.';

  @override
  Future<ToolResult> run(Map<String, Object?> args) async {
    final app = args['app'];
    const supported = {
      'telegram',
      'whatsapp',
      'youtube',
      'chrome',
      'instagram',
    };
    if (app is! String || !supported.contains(app)) {
      return const ToolResult.failure(AppStrings.actionFailed);
    }
    await bridge.call('openApplication', {'app': app});
    return ToolResult.success('Барномаи $app кушода шуд.');
  }
}
