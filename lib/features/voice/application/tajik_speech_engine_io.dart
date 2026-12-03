import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

/// Offline Tajik speech recognition based on the Apache-2.0
/// alphacep/vosk-model-tajik Zipformer2 model and sherpa-onnx.
class TajikSpeechEngineImpl {
  static const _revision = 'b4900abb39cad697d97d6091a262bbca41fab49c';
  static const _baseUrl =
      'https://huggingface.co/alphacep/vosk-model-tajik/resolve/$_revision';

  static const _files = <String, String>{
    'encoder.onnx': '578dbd5fcf69856c48affe9668bf0488eb2e141d6cc97bdd8cd4aa5244625be0',
    'decoder.onnx': '8f0165818d7987052fb1a4396a7523210ac96563fb020e0e6e75aaa2f088475f',
    'joiner.onnx': 'a1ca9a59dfbee86a7e57dafd49913ae54044dd614942d148c0c785e77a4361a0',
  };

  final AudioRecorder _recorder = AudioRecorder();
  final http.Client _client = http.Client();
  final BytesBuilder _audio = BytesBuilder(copy: false);

  StreamSubscription<Uint8List>? _audioSubscription;
  sherpa.OfflineRecognizer? _recognizer;
  bool _recording = false;

  bool get isRecording => _recording;
  bool get isReady => _recognizer != null;

  /// Downloads the model only after the user requests offline voice input.
  /// The model is about 264 MB; it is not bundled into the APK.
  Future<void> prepare({
    void Function(String file, int received, int total)? onProgress,
  }) async {
    if (_recognizer != null) return;

    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/models/tajik-zipformer2');
    await directory.create(recursive: true);

    for (final entry in _files.entries) {
      await _ensureModelFile(
        directory: directory,
        fileName: entry.key,
        relativePath: 'am-onnx/${entry.key}',
        expectedSha256: entry.value,
        onProgress: onProgress,
      );
    }

    final tokens = File('${directory.path}/tokens.txt');
    if (!await tokens.exists() || await tokens.length() < 1000) {
      await _downloadFile(
        url: '$_baseUrl/lang/tokens.txt',
        destination: tokens,
        onProgress: (received, total) =>
            onProgress?.call('tokens.txt', received, total),
      );
    }

    sherpa.initBindings();
    final model = sherpa.OfflineModelConfig(
      transducer: sherpa.OfflineTransducerModelConfig(
        encoder: '${directory.path}/encoder.onnx',
        decoder: '${directory.path}/decoder.onnx',
        joiner: '${directory.path}/joiner.onnx',
      ),
      tokens: tokens.path,
      numThreads: 2,
      provider: 'cpu',
      modelType: 'zipformer2',
    );

    _recognizer = await sherpa.OfflineRecognizer.createAsync(
      sherpa.OfflineRecognizerConfig(
        model: model,
        feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
        decodingMethod: 'greedy_search',
      ),
    );
  }

  Future<void> _ensureModelFile({
    required Directory directory,
    required String fileName,
    required String relativePath,
    required String expectedSha256,
    void Function(String file, int received, int total)? onProgress,
  }) async {
    final file = File('${directory.path}/$fileName');
    if (await file.exists()) {
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() == expectedSha256) return;
      await file.delete();
    }

    await _downloadFile(
      url: '$_baseUrl/$relativePath',
      destination: file,
      onProgress: (received, total) =>
          onProgress?.call(fileName, received, total),
    );

    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != expectedSha256) {
      await file.delete();
      throw StateError('Санҷиши SHA-256 барои $fileName нодуруст аст.');
    }
  }

  Future<void> _downloadFile({
    required String url,
    required File destination,
    void Function(int received, int total)? onProgress,
  }) async {
    final response = await _client.send(
      http.Request('GET', Uri.parse(url))
        ..headers['User-Agent'] = 'JARVIS-AI-TajikVoice/1.0',
    );
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Боргирии модели овозӣ ноком шуд: HTTP ${response.statusCode}',
        uri: Uri.parse(url),
      );
    }

    final temporary = File('${destination.path}.part');
    final sink = temporary.openWrite();
    var received = 0;
    var lastReported = 0;
    final total = response.contentLength ?? 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (received - lastReported >= 1024 * 1024 ||
            (total > 0 && received >= total)) {
          onProgress?.call(received, total);
          lastReported = received;
        }
      }
      await sink.flush();
      await sink.close();
      if (await destination.exists()) await destination.delete();
      await temporary.rename(destination.path);
    } catch (_) {
      await sink.close();
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }

  Future<void> startRecording() async {
    if (_recognizer == null) {
      throw StateError('Аввал модели овозии тоҷикӣ бояд боргирӣ шавад.');
    }
    if (!await _recorder.hasPermission()) {
      throw StateError('Иҷозати истифодаи микрофон дода нашудааст.');
    }

    _audio.clear();
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: true,
        echoCancel: true,
        noiseSuppress: true,
      ),
    );
    _audioSubscription = stream.listen(_audio.add);
    _recording = true;
  }

  Future<String> stopAndTranscribe() async {
    if (!_recording || _recognizer == null) return '';
    await _recorder.stop();
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    _recording = false;

    final bytes = _audio.takeBytes();
    final sampleCount = bytes.lengthInBytes ~/ 2;
    if (sampleCount < 1600) return '';

    final pcm = Int16List.view(
      bytes.buffer,
      bytes.offsetInBytes,
      sampleCount,
    );
    final samples = Float32List(sampleCount);
    for (var i = 0; i < sampleCount; i++) {
      samples[i] = pcm[i] / 32768.0;
    }

    final stream = _recognizer!.createStream();
    try {
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      _recognizer!.decode(stream);
      return normalizeTajikTranscript(_recognizer!.getResult(stream).text);
    } finally {
      stream.free();
    }
  }

  Future<void> dispose() async {
    if (_recording) {
      await _recorder.stop();
    }
    await _audioSubscription?.cancel();
    _recognizer?.free();
    _recognizer = null;
    await _recorder.dispose();
    _client.close();
  }
}

/// Cleans spacing without transliterating or deleting Tajik-specific letters.
String normalizeTajikTranscript(String input) {
  return input
      .replaceAll('\u00A0', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
