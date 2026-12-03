import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

/// Lightweight, local wake-word detector for the spoken name "Jarvis".
///
/// The upstream KWS model is English-only, not Tajik-trained.
/// "Jarvis" is supplied as the upstream English BPE token sequence and must be field-tested
/// with Tajik-accented speech before this detector can be treated as reliable.
class JarvisWakeWordEngine {
  static const _archiveUrl =
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/'
      'sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2';
  static const _archiveSha256 =
      'f170013b4716e41b62b9bfd809687c207cef798ef9bc6534d524e17af9b6561a';

  static const _encoderName =
      'encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
  static const _decoderName =
      'decoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
  static const _joinerName =
      'joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx';

  sherpa.KeywordSpotter? _spotter;
  sherpa.OnlineStream? _stream;

  bool get isReady => _spotter != null && _stream != null;

  Future<void> prepare({
    void Function(int received, int total)? onProgress,
  }) async {
    if (isReady) return;

    final support = await getApplicationSupportDirectory();
    final modelDir = Directory('${support.path}/models/jarvis-kws-gigaspeech-en');
    await modelDir.create(recursive: true);

    final encoder = File('${modelDir.path}/encoder.onnx');
    final decoder = File('${modelDir.path}/decoder.onnx');
    final joiner = File('${modelDir.path}/joiner.onnx');
    final tokens = File('${modelDir.path}/tokens.txt');
    final keywords = File('${modelDir.path}/keywords.txt');

    final filesReady = await encoder.exists() &&
        await encoder.length() > 1000000 &&
        await decoder.exists() &&
        await decoder.length() > 100000 &&
        await joiner.exists() &&
        await joiner.length() > 10000 &&
        await tokens.exists() &&
        await tokens.length() > 1000 &&
        await keywords.exists() &&
        await keywords.length() > 10;

    if (!filesReady) {
      final response = await http.get(Uri.parse(_archiveUrl)).timeout(
        const Duration(minutes: 5),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Боргирии модели бедоркунӣ ноком шуд: HTTP ${response.statusCode}',
          uri: Uri.parse(_archiveUrl),
        );
      }
      onProgress?.call(response.bodyBytes.length, response.bodyBytes.length);

      final digest = sha256.convert(response.bodyBytes).toString();
      if (digest != _archiveSha256) {
        throw StateError('Санҷиши SHA-256 барои модели бедоркунӣ нодуруст аст.');
      }

      final tarBytes = BZip2Decoder().decodeBytes(response.bodyBytes);
      final archive = TarDecoder().decodeBytes(tarBytes);
      final wanted = <String, File>{
        _encoderName: encoder,
        _decoderName: decoder,
        _joinerName: joiner,
        'tokens.txt': tokens,
      };

      for (final entry in archive) {
        if (!entry.isFile) continue;
        final name = entry.name.split('/').last;
        final destination = wanted[name];
        if (destination == null) continue;
        await destination.writeAsBytes(entry.content as List<int>, flush: true);
        wanted.remove(name);
      }

      if (wanted.isNotEmpty) {
        throw StateError(
          'Дар модели KWS файлҳои зарурӣ ёфт нашуданд: ${wanted.keys.join(', ')}',
        );
      }

      // BPE keyword tokenisation adapted from judejulius/jarvis VoiceInput.kt (MIT).
      // This is the matching GigaSpeech English KWS model, not the previous zh-en model.
      await keywords.writeAsString(
        '▁HE Y ▁JA R VI S :2.0 #0.1 @HEY_JARVIS\\n'
        '▁JA R VI S :2.0 #0.15 @JARVIS\\n',
        flush: true,
      );
    }

    sherpa.initBindings();
    final model = sherpa.OnlineModelConfig(
      transducer: sherpa.OnlineTransducerModelConfig(
        encoder: encoder.path,
        decoder: decoder.path,
        joiner: joiner.path,
      ),
      tokens: tokens.path,
      numThreads: 1,
      provider: 'cpu',
      debug: false,
      modelType: 'zipformer2',
      modelingUnit: 'bpe',
    );

    _spotter = sherpa.KeywordSpotter(
      sherpa.KeywordSpotterConfig(
        feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
        model: model,
        keywordsFile: keywords.path,
        keywordsScore: 2.0,
        keywordsThreshold: 0.1,
      ),
    );
    _stream = _spotter!.createStream();
  }

  /// Feed one mono PCM16 chunk. Returns true once the wake word is detected.
  bool acceptPcm16(Uint8List bytes) {
    final spotter = _spotter;
    final stream = _stream;
    if (spotter == null || stream == null || bytes.length < 2) return false;

    final sampleCount = bytes.lengthInBytes ~/ 2;
    final data = ByteData.sublistView(bytes);
    final samples = Float32List(sampleCount);
    for (var i = 0; i < sampleCount; i++) {
      samples[i] = data.getInt16(i * 2, Endian.little) / 32768.0;
    }

    stream.acceptWaveform(samples: samples, sampleRate: 16000);
    while (spotter.isReady(stream)) {
      spotter.decode(stream);
      final keyword = spotter.getResult(stream).keyword.trim();
      if (keyword.isNotEmpty) {
        spotter.reset(stream);
        return keyword.toUpperCase().contains('JARVIS');
      }
    }
    return false;
  }

  void dispose() {
    _stream?.free();
    _stream = null;
    _spotter?.free();
    _spotter = null;
  }
}
