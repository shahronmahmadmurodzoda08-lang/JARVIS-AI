import 'package:jarvis_ai/ai/memory/local_memory_store.dart';
import 'package:jarvis_ai/ai/tools/jarvis_tool.dart';

class RememberNoteTool implements JarvisTool {
  RememberNoteTool(this._memory);
  final LocalMemoryStore _memory;
  @override
  String get name => 'rememberNote';
  @override
  String get description => 'Save a short note explicitly requested by the user.';
  @override
  Set<ToolPermission> get requiredPermissions => const {};
  @override
  Future<ToolResult> execute(Map<String, Object?> args) async {
    final note = args['text'];
    if (note is! String || note.trim().isEmpty) {
      return const ToolResult.failure('Матни хотира холӣ аст.');
    }
    try {
      await _memory.remember(note);
      return const ToolResult.success('Дар хотираи маҳаллии JARVIS нигоҳ дошта шуд.');
    } on ArgumentError {
      return const ToolResult.failure('Ин матн холӣ ё дорои маълумоти махфӣ аст; онро нигоҳ намедорам.');
    }
  }
}

class ForgetAllMemoriesTool implements JarvisTool {
  ForgetAllMemoriesTool(this._memory);
  final LocalMemoryStore _memory;
  @override
  String get name => 'forgetAllMemories';
  @override
  String get description => 'Delete all locally saved JARVIS notes.';
  @override
  Set<ToolPermission> get requiredPermissions => const {};
  @override
  Future<ToolResult> execute(Map<String, Object?> args) async {
    await _memory.forgetAll();
    return const ToolResult.success('Ҳамаи ёддоштҳои маҳаллӣ пок карда шуданд.');
  }
}
