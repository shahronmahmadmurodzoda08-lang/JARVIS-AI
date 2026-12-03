import 'package:flutter_test/flutter_test.dart';
import 'package:jarvis_ai/ai/intent/local_intent_parser.dart';

void main() {
  const parser = LocalIntentParser();

  test('theme command is parsed only with wake word', () {
    final call = parser.parse('JARVIS, theme-ро dark кун');
    expect(call?.name, 'changeTheme');
    expect(call?.args['mode'], 'dark');
  });

  test('Tajik Cyrillic wake word is recognized', () {
    final call = parser.parse('Ҷарвис, забонро ба русӣ иваз кун');
    expect(call?.name, 'changeLanguage');
    expect(call?.args['language'], 'russian');
  });

  test('Tajik spoken volume command is recognized', () {
    final call = parser.parse('Ҷарвис, садоро нишон деҳ');
    expect(call?.name, 'getVolume');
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

  test('explicit remember request is parsed', () {
    final call = parser.parse('JARVIS, дар хотир дор номи лоиҳа SADO AI аст');
    expect(call?.name, 'rememberNote');
    expect(call?.args['text'], 'номи лоиҳа sado ai аст');
  });

  test('destructive forget-all request is not executed without confirmation', () {
    expect(parser.parse('JARVIS, ҳамаи хотираро пок кун'), isNull);
  });

  test('Telegram launch command is parsed locally', () {
    final call = parser.parse('Ҷарвис, Telegram-ро кушо');
    expect(call?.name, 'openApplication');
    expect(call?.args['app'], 'telegram');
  });

  test('WhatsApp launch command is parsed locally', () {
    final call = parser.parse('Jarvis, WhatsApp-ро кушо');
    expect(call?.name, 'openApplication');
    expect(call?.args['app'], 'whatsapp');
  });

  test('mentioning an app without an open command does not launch it', () {
    expect(parser.parse('Jarvis, Telegram-ро нишон деҳ'), isNull);
  });

  test('a question is conversation, not an action', () {
    expect(parser.parse('WhatsApp чист?'), isNull);
    expect(parser.parse('theme чист?'), isNull);
  });
}
