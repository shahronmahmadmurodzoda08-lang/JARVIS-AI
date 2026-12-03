class JarvisWakeWordServiceImpl {
  static void initialize() {}

  static Future<bool> get isRunning async => false;

  static Future<void> start() async {
    throw UnsupportedError('Hands-free JARVIS is supported on Android only.');
  }

  static Future<void> stop() async {}

  static void addTaskDataCallback(void Function(Object data) callback) {}

  static void removeTaskDataCallback(void Function(Object data) callback) {}
}
