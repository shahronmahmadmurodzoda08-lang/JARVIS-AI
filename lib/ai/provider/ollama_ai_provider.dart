import 'dart:convert';

import 'package:http/http.dart' as http;

import 'ai_provider.dart';

/// Ollama Chat API client. Configure the server with --dart-define.
class OllamaAiProvider implements AiProvider {
  OllamaAiProvider({
    required this.baseUrl,
    this.model = 'qwen2.5:3b',
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String model;
  final http.Client _client;

  @override
  Future<String> reply(String userText) async {
    final configuredUrl = baseUrl.trim();
    if (configuredUrl.isEmpty) {
      throw const AiProviderException(
        'Сервери AI пайваст нест. Суроғаи Ollama-ро ҳангоми сохтани APK танзим кунед.',
      );
    }

    final uri = Uri.tryParse(
      '${configuredUrl.replaceFirst(RegExp(r'/+$'), '')}/api/chat',
    );
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const AiProviderException('Суроғаи сервери Ollama нодуруст аст.');
    }

    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': model,
              'stream': false,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'Ту JARVIS, ёрдамчии зеҳни сунъӣ ҳастӣ. '
                      'Ба забони корбар ҷавоб деҳ. Агар корбар тоҷикӣ нависад, '
                      'бо забони тоҷикии равон ва бо ҳарфҳои дуруст ҷавоб деҳ.',
                },
                {'role': 'user', 'content': userText},
              ],
            }),
          )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode != 200) {
        throw AiProviderException(
          'Сервери AI хатогӣ дод (HTTP ${response.statusCode}).',
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw const AiProviderException('Ҷавоби сервери AI нодуруст аст.');
      }

      final message = data['message'];
      final content = message is Map ? message['content'] : null;
      if (content is! String || content.trim().isEmpty) {
        throw const AiProviderException('Сервер ҷавоби холӣ фиристод.');
      }
      return content.trim();
    } on AiProviderException {
      rethrow;
    } on http.ClientException {
      throw const AiProviderException(
        'Ба сервери AI пайваст нашуд. Интернет ва суроғаи серверро санҷед.',
      );
    } on FormatException {
      throw const AiProviderException('Ҷавоби сервери AI хонда нашуд.');
    } catch (_) {
      throw const AiProviderException(
        'Пайвастшавӣ ба AI қатъ шуд ё вақти ҷавоб тамом гардид.',
      );
    }
  }

  void close() => _client.close();
}
