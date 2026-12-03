
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../settings/application/settings_controller.dart';
import '../../settings/domain/app_settings.dart';
import '../application/chat_controller.dart';
import '../domain/chat_message.dart';
import '../../voice/application/tajik_speech_engine.dart';
import '../../voice/application/jarvis_wake_word_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _textController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TajikSpeechEngine _tajikSpeech = TajikSpeechEngine();

  bool _preparingTajik = false;
  double? _voiceProgress;
  String? _voiceStatus;
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _wakeServiceRunning = false;
  bool _wakeServiceBusy = false;

  bool get _supportsWakeService =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_supportsWakeService) {
      JarvisWakeWordService.addTaskDataCallback(_onWakeServiceData);
      unawaited(_refreshWakeServiceStatus());
    }
    if (ref.read(settingsProvider).language != AppLanguage.tajik) {
      _initializeSpeech();
    }
  }

  Future<void> _initializeSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() => _isListening = status == 'listening');
        },
        onError: (error) {
          if (!mounted) return;
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Хатои микрофон: ${error.errorMsg}'),
            ),
          );
        },
      );

      if (mounted) {
        setState(() => _speechAvailable = available);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _speechAvailable = false);
      }
    }
  }

  @override
  void dispose() {
    if (_supportsWakeService) {
      JarvisWakeWordService.removeTaskDataCallback(_onWakeServiceData);
    }
    _speech.stop();
    _tts.stop();
    unawaited(_tajikSpeech.dispose());
    _textController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    await ref.read(chatProvider.notifier).sendText(text);
    if (!mounted) return;

    final messages = ref.read(chatProvider);
    if (messages.isNotEmpty &&
        messages.last.author == MessageAuthor.jarvis) {
      await _speak(messages.last.text);
    }
  }

  Future<void> _speak(String text) async {
    final settings = ref.read(settingsProvider);
    try {
      await _tts.setLanguage(_localeFor(settings.language));
      await _tts.setSpeechRate(settings.speechSpeed);
      await _tts.setPitch(
        settings.voice == VoiceType.female ? 1.15 : 0.9,
      );
      await _tts.speak(text);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Синтези овоз дастрас нест. Забони интихобшудаи TTS-ро санҷ.',
          ),
        ),
      );
    }
  }

  Future<void> _onMicPressed() async {
    if (_wakeServiceRunning) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Гӯшкунии заминавӣ фаъол аст. Барои истифодаи микрофони чат аввал JARVIS-ро хомӯш кунед.',
          ),
        ),
      );
      return;
    }
    if (ref.read(settingsProvider).language == AppLanguage.tajik) {
      await _onTajikMicPressed();
      return;
    }

    if (_isListening) {
      await _speech.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }
      return;
    }

    if (!_speechAvailable) {
      await _initializeSpeech();
      if (!_speechAvailable) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Шинохти овоз дастрас нест. '
              'Иҷозати микрофон ва интернетро санҷ.',
            ),
          ),
        );
        return;
      }
    }

    final language = ref.read(settingsProvider).language;

    try {
      await _speech.listen(
        localeId: _localeFor(language),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: stt.ListenMode.confirmation,
        ),
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _textController.text = result.recognizedWords;
            _isListening = !result.finalResult;
          });

          _textController.selection = TextSelection.collapsed(
            offset: _textController.text.length,
          );
        },
      );

      if (mounted) {
        setState(() => _isListening = true);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Микрофонро оғоз карда натавонистам.'),
        ),
      );
    }
  }

  Future<void> _onTajikMicPressed() async {
    if (_preparingTajik) return;

    if (_tajikSpeech.isRecording) {
      setState(() {
        _preparingTajik = true;
        _voiceStatus = 'Сухани тоҷикӣ коркард мешавад...';
        _voiceProgress = null;
      });
      try {
        final transcript = await _tajikSpeech.stopAndTranscribe();
        if (!mounted) return;
        setState(() {
          _textController.text = transcript;
          _textController.selection = TextSelection.collapsed(
            offset: transcript.length,
          );
          _isListening = false;
          _preparingTajik = false;
          _voiceStatus = transcript.isEmpty
              ? 'Сухан равшан нашинохта шуд. Боз кӯшиш кунед.'
              : 'Матни тоҷикӣ шинохта шуд. Пеш аз фиристодан санҷед.';
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _preparingTajik = false;
          _voiceStatus = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Хатои шинохти тоҷикӣ: $error')),
        );
      }
      return;
    }

    try {
      if (!_tajikSpeech.isReady) {
        final accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Модели овозии тоҷикӣ'),
            content: const Text(
              'Барои шинохти тоҷикӣ бе интернет модели тақрибан 264 MB '
              'боргирӣ мешавад. Он танҳо баъди тасдиқи шумо боргирӣ мешавад '
              'ва баъд дар телефон мемонад.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Баъдтар'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Боргирӣ'),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;

        setState(() {
          _preparingTajik = true;
          _voiceStatus = 'Модели тоҷикӣ боргирӣ мешавад...';
          _voiceProgress = 0;
        });
        await _tajikSpeech.prepare(
          onProgress: (file, received, total) {
            if (!mounted) return;
            setState(() {
              _voiceStatus = 'Боргирӣ: $file';
              _voiceProgress = total > 0
                  ? (received / total).clamp(0.0, 1.0)
                  : null;
            });
          },
        );
      }

      await _tajikSpeech.startRecording();
      if (!mounted) return;
      setState(() {
        _isListening = true;
        _preparingTajik = false;
        _voiceProgress = null;
        _voiceStatus = 'Гӯш мекунам — ба тоҷикӣ сухан гӯед...';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _preparingTajik = false;
        _voiceProgress = null;
        _voiceStatus = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Муҳаррики тоҷикӣ оғоз нашуд: $error')),
      );
    }
  }


  Future<void> _refreshWakeServiceStatus() async {
    if (!_supportsWakeService) return;
    final running = await JarvisWakeWordService.isRunning;
    if (mounted) setState(() => _wakeServiceRunning = running);
  }

  void _onWakeServiceData(Object data) {
    if (data is! Map) return;
    final event = data['event'];
    if (!mounted) return;

    if (event == 'wake_ready') {
      setState(() => _wakeServiceRunning = true);
    } else if (event == 'wake_stopped') {
      setState(() => _wakeServiceRunning = false);
    } else if (event == 'wake_word') {
      setState(() => _wakeServiceRunning = true);
    } else if (event == 'command_listening') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('JARVIS гӯш мекунад — фармонро гӯед.')),
      );
    } else if (event == 'command_text') {
      final transcript = (data['text'] as String? ?? '').trim();
      if (transcript.isNotEmpty) {
        _textController.text = 'Ҷарвис, $transcript';
        unawaited(_send());
      }
    } else if (event == 'command_empty') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Фармон нашинохта шуд. Боз «Ҷарвис» гӯед.')),
      );
    } else if (event == 'command_error') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Хатои коркарди фармон: ${data['message'] ?? 'номаълум'}')),
      );
    } else if (event == 'wake_error') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Хатои хизмати овозӣ: ${data['message'] ?? 'номаълум'}'),
        ),
      );
    }
  }

  Future<void> _toggleWakeService() async {
    if (!_supportsWakeService || _wakeServiceBusy) return;
    if (!_wakeServiceRunning && (_isListening || _preparingTajik)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Аввал сабти овози ҷориро анҷом диҳед, баъд гӯшкунии заминавиро фаъол кунед.',
          ),
        ),
      );
      return;
    }
    setState(() => _wakeServiceBusy = true);
    try {
      if (await JarvisWakeWordService.isRunning) {
        await JarvisWakeWordService.stop();
      } else {
        final accepted = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Фаъол кардани JARVIS'),
            content: const Text(
              'Модели бедоркунӣ тақрибан 33 MB ва модели шинохти тоҷикӣ тақрибан 264 MB аст. '
              'Агар модели тоҷикӣ ҳанӯз боргирӣ нашуда бошад, ҳоло бо иҷозати шумо боргирӣ мешавад. '
              'Микрофон дар пасзамина фаъол мемонад ва огоҳиномаи доимӣ нишон дода мешавад. '
              'Овози муҳит ба сервер фиристода намешавад. Агар фармон маҳаллӣ набошад, танҳо матни шинохташуда ба Ollama endpoint-и танзимшуда фиристода мешавад. Барои қатъ кардан тугмаи «Хомӯш»-ро '
              'дар огоҳинома ё ҳамин тугмаро истифода баред. Модели бедоркунӣ англисӣ/чинӣ аст; '
              'талаффузи тоҷикӣ бояд дар телефони воқеӣ санҷида шавад.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Бекор'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Иҷозат медиҳам'),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;

        if (!_tajikSpeech.isReady) {
          final downloader = TajikSpeechEngine();
          setState(() {
            _preparingTajik = true;
            _voiceStatus = 'Модели шинохти тоҷикӣ боргирӣ мешавад...';
            _voiceProgress = 0;
          });
          try {
            await downloader.prepare(
              onProgress: (file, received, total) {
                if (!mounted) return;
                setState(() {
                  _voiceStatus = 'Боргирии модели тоҷикӣ: $file';
                  _voiceProgress = total > 0
                      ? (received / total).clamp(0.0, 1.0)
                      : null;
                });
              },
            );
          } finally {
            await downloader.dispose();
            if (mounted) {
              setState(() {
                _preparingTajik = false;
                _voiceStatus = null;
                _voiceProgress = null;
              });
            }
          }
        }
        if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
          throw StateError(
            'Барномаи JARVIS бояд дар пеши экран бошад, вақте ки гӯшкунии микрофон фаъол карда мешавад.',
          );
        }
        await JarvisWakeWordService.start();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Хизмати JARVIS оғоз нашуд: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _wakeServiceBusy = false);
        await _refreshWakeServiceStatus();
      }
    }
  }

  String _localeFor(AppLanguage language) {
    switch (language) {
      case AppLanguage.tajik:
        return 'tg-TJ';
      case AppLanguage.russian:
        return 'ru-RU';
      case AppLanguage.english:
        return 'en-US';
      case AppLanguage.german:
        return 'de-DE';
      case AppLanguage.arabic:
        return 'ar-SA';
      case AppLanguage.spanish:
        return 'es-ES';
      case AppLanguage.portuguese:
        return 'pt-BR';
      case AppLanguage.korean:
        return 'ko-KR';
      case AppLanguage.chinese:
        return 'zh-CN';
      case AppLanguage.japanese:
        return 'ja-JP';
      case AppLanguage.italian:
        return 'it-IT';
      case AppLanguage.turkish:
        return 'tr-TR';
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: [
          if (_supportsWakeService)
            IconButton(
            tooltip: _wakeServiceRunning
                ? 'Хомӯш кардани гӯшкунии JARVIS'
                : 'Фаъол кардани гӯшкунии JARVIS',
            icon: _wakeServiceBusy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_wakeServiceRunning ? Icons.hearing : Icons.hearing_disabled),
            onPressed: _wakeServiceBusy ? null : _toggleWakeService,
          ),
          IconButton(
            tooltip: 'Идоракунии даст',
            icon: const Icon(Icons.gesture),
            onPressed: () async {
              try {
                await const MethodChannel('com.jarvis.jarvis_ai/tools')
                    .invokeMethod<void>('openGestureControl');
              } on PlatformException {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Модули идоракунии даст дастрас нест.'),
                  ),
                );
              }
            },
          ),
          IconButton(
            tooltip: AppStrings.settings,
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Image(
                image: AssetImage('assets/icon/app_icon.png'),
                width: 156,
                height: 156,
                fit: BoxFit.contain,
                semanticLabel: 'JARVIS AI logo',
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: messages.length,
                itemBuilder: (context, index) =>
                    _MessageBubble(message: messages[index]),
              ),
            ),
            if (_voiceStatus != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _voiceStatus!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (_voiceProgress != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: _voiceProgress),
                    ],
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton.filled(
                    tooltip: _isListening
                        ? 'Қатъ кардани микрофон'
                        : 'Микрофон',
                    icon: _preparingTajik
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                          ),
                    onPressed: _preparingTajik ? null : _onMicPressed,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: _isListening
                            ? 'Гӯш карда истодаам...'
                            : AppStrings.typeMessage,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Фиристодан',
                    icon: const Icon(Icons.send),
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.author == MessageAuthor.user;

    return Align(
      alignment: isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.blue.withValues(alpha: 0.3)
              : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUser ? AppColors.blue : AppColors.metal,
          ),
        ),
        child: Text(
          message.text,
          style: const TextStyle(
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
