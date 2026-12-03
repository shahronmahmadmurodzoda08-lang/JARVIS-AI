class TajikSpeechEngineImpl {
  bool get isRecording => false;
  bool get isReady => false;

  Future<void> prepare({
    void Function(String file, int received, int total)? onProgress,
  }) async {
    throw UnsupportedError('Offline Tajik ASR is not available on this platform.');
  }

  Future<void> startRecording() async {
    throw UnsupportedError('Offline Tajik ASR is not available on this platform.');
  }

  Future<String> stopAndTranscribe() async => '';

  Future<void> dispose() async {}
}
