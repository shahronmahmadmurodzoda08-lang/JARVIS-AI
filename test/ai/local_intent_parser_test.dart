import 'package:flutter_test/flutter_test.dart';
import 'package:jarvis_ai/ai/intent/local_intent_parser.dart';

void main() {
  const parser = LocalIntentParser();

  test('theme command is parsed only with wake word', () {
    final call = parser.parse('JARVIS, theme-ро dark кун');
    expect(call?.name, 'changeTheme');
    expect(call?.args['mode'], 'dark');
  });

  test('command without wake word is not executed', () {
    expect(parser.parse('theme dark кун'), isNull);
  });

  test('language command is parsed', () {
    final call = parser.parse('JARVIS, забонро ба русӣ иваз кун');
    expect(call?.name, 'changeLanguage');
    expect(call?.args['language'], 'russian');
  });

  test('female voice command is parsed', () {
    final call = parser.parse('JARVIS, овозатро занона кун');
    expect(call?.name, 'changeVoice');
    expect(call?.args['voice'], 'female');
  });

  test('speech speed command is parsed', () {
    final call = parser.parse('JARVIS, суръати овозатро кам кун');
    expect(call?.name, 'changeSpeechSpeed');
    expect(call?.args['delta'], -0.1);
  });

  test('opens WhatsApp only for an explicit wake-word command', () {
    final call = parser.parse('JARVIS, WhatsApp кушо');
    expect(call?.name, 'openApp');
    expect(call?.args['app'], 'whatsapp');
  });

  test('creates an SMS draft from dictated text', () {
    final call = parser.parse('JARVIS, SMS ба +992900000000 навис: Салом, чӣ хабар?');
    expect(call?.name, 'composeSms');
    expect(call?.args['phone'], '+992900000000');
    expect(call?.args['message'], 'Салом, чӣ хабар?');
  });

  test('does not open apps without wake word', () {
    expect(parser.parse('WhatsApp кушо'), isNull);
  });

  test('a question is conversation, not an action', () {
    expect(parser.parse('WhatsApp чист?'), isNull);
    expect(parser.parse('theme чист?'), isNull);
  });
}
