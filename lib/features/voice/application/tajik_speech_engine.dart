import 'tajik_speech_engine_stub.dart'
    if (dart.library.io) 'tajik_speech_engine_io.dart' as platform;

/// Platform-neutral interface for the offline Tajik ASR engine.
class TajikSpeechEngine {
  final platform.TajikSpeechEngineImpl _engine =
      platform.TajikSpeechEngineImpl();

  bool get isRecording => _engine.isRecording;
  bool get isReady => _engine.isReady;

  Future<void> prepare({
    void Function(String file, int received, int total)? onProgress,
  }) =>
      _engine.prepare(onProgress: onProgress);

  Future<void> startRecording() => _engine.startRecording();

  Future<String> stopAndTranscribe() => _engine.stopAndTranscribe();

  Future<void> dispose() => _engine.dispose();
}

/// Pure text normalization is shared by tests and all platform builds.
String normalizeTajikTranscript(String input) {
  return input
      .replaceAll('\u00A0', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
