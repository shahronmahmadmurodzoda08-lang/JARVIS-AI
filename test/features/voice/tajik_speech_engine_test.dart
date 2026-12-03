import 'package:flutter_test/flutter_test.dart';
import 'package:jarvis_ai/features/voice/application/tajik_speech_engine.dart';

void main() {
  group('normalizeTajikTranscript', () {
    test('preserves Tajik-specific letters', () {
      const source = 'Ҳа, қадам ба қадам бо ғояи ҷолиб, ӯ ва ӣ, инчунин ъ.';
      expect(normalizeTajikTranscript(source), source);
    });

    test('collapses repeated whitespace without transliteration', () {
      expect(
        normalizeTajikTranscript('  Ҷарвис   ҳозир\nомода аст.  '),
        'Ҷарвис ҳозир омода аст.',
      );
    });

    test('returns empty text for whitespace-only recognition', () {
      expect(normalizeTajikTranscript(' \n  '), isEmpty);
    });
  });
}
