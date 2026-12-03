import 'jarvis_wake_word_service_stub.dart'
    if (dart.library.io) 'jarvis_wake_word_service_io.dart' as platform;

/// Platform-neutral facade; the web build gets a harmless unsupported stub.
class JarvisWakeWordService {
  static void initialize() => platform.JarvisWakeWordServiceImpl.initialize();

  static Future<bool> get isRunning =>
      platform.JarvisWakeWordServiceImpl.isRunning;

  static Future<void> start() => platform.JarvisWakeWordServiceImpl.start();

  static Future<void> stop() => platform.JarvisWakeWordServiceImpl.stop();

  static void addTaskDataCallback(void Function(Object data) callback) =>
      platform.JarvisWakeWordServiceImpl.addTaskDataCallback(callback);

  static void removeTaskDataCallback(void Function(Object data) callback) =>
      platform.JarvisWakeWordServiceImpl.removeTaskDataCallback(callback);
}
