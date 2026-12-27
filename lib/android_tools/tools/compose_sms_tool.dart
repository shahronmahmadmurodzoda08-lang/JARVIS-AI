import 'package:jarvis_ai/ai/tools/jarvis_tool.dart';
import 'package:jarvis_ai/android_tools/bridge_tool.dart';

/// Паёми SMS-ро дар барномаи паёмрасон ҳамчун draft мекушояд; худкор намефиристад.
class ComposeSmsTool extends BridgeTool {
  const ComposeSmsTool(super.bridge);

  @override
  String get name => 'composeSms';

  @override
  String get description => 'SMS draft месозад ва барои санҷиш ба барномаи паёмрасон мегузарад.';

  @override
  Future<ToolResult> run(Map<String, Object?> args) async {
    final message = args['message'];
    final phone = args['phone'] ?? '';
    if (message is! String || message.trim().isEmpty || phone is! String) {
      return const ToolResult.failure('Матни паём ё рақами телефон нодуруст аст.');
    }
    await bridge.call('composeSms', {'phone': phone, 'message': message.trim()});
    return const ToolResult.success('Паём омода шуд. Пеш аз фиристодан онро санҷ ва худат тасдиқ кун.');
  }
}
