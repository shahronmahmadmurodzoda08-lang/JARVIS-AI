import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:record/record.dart';

import 'jarvis_wake_word_engine.dart';
import 'tajik_speech_engine.dart';

@pragma('vm:entry-point')
void jarvisWakeWordTaskCallback() {
  FlutterForegroundTask.setTaskHandler(JarvisWakeWordTaskHandler());
}

/// Runs only after the user explicitly enables hands-free mode in the app.
class JarvisWakeWordTaskHandler extends TaskHandler {
  final JarvisWakeWordEngine _engine = JarvisWakeWordEngine();
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _audioSubscription;
  TajikSpeechEngine? _commandEngine;
  bool _stopping = false;
  bool _handlingWakeWord = false;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    try {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI',
        notificationText: 'Модели бедоркунӣ омода мешавад...',
      );
      await _engine.prepare();
      _recorder = AudioRecorder();
      if (!await _recorder!.hasPermission()) {
        throw StateError('Иҷозати микрофон дода нашудааст.');
      }
      await _startWakeStream();

      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI фаъол аст',
        notificationText: 'Калимаи «Ҷарвис»-ро интизор аст',
      );
      FlutterForegroundTask.sendDataToMain({'event': 'wake_ready'});
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'wake_error',
        'message': error.toString(),
      });
      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI',
        notificationText: 'Оғози гӯшкунӣ ноком шуд. Барномаро кушоед.',
      );
      await FlutterForegroundTask.stopService();
    }
  }

  Future<void> _startWakeStream() async {
    final recorder = _recorder;
    if (_stopping || recorder == null) return;

    final stream = await recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: true,
        echoCancel: true,
        noiseSuppress: true,
      ),
    );

    _audioSubscription = stream.listen(
      _onAudio,
      onError: (Object error, StackTrace stackTrace) {
        FlutterForegroundTask.sendDataToMain({
          'event': 'wake_error',
          'message': error.toString(),
        });
        unawaited(FlutterForegroundTask.updateService(
          notificationTitle: 'JARVIS AI',
          notificationText: 'Хатои микрофон. Барои қатъ кардан ламс кунед.',
        ));
      },
    );
  }

  void _onAudio(Uint8List chunk) {
    if (_stopping || _handlingWakeWord) return;
    try {
      if (_engine.acceptPcm16(chunk)) {
        unawaited(_captureVoiceCommand());
      }
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'wake_error',
        'message': error.toString(),
      });
    }
  }

  Future<void> _captureVoiceCommand() async {
    if (_handlingWakeWord || _stopping) return;
    _handlingWakeWord = true;
    final commandEngine = TajikSpeechEngine();
    _commandEngine = commandEngine;

    try {
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      await _recorder?.stop();

      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI бедор шуд',
        notificationText: 'Фармонро гӯед...',
      );
      FlutterForegroundTask.sendDataToMain({'event': 'wake_word'});

      // A short pause prevents the wake-word audio from entering the command.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (_stopping) return;

      // The UI asks permission and downloads this 264 MB Tajik model before
      // enabling hands-free mode. prepare() reuses the verified local files.
      await commandEngine.prepare();
      await commandEngine.startRecording();
      FlutterForegroundTask.sendDataToMain({'event': 'command_listening'});
      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI гӯш мекунад',
        notificationText: 'Фармонро дар давоми 8 сония гӯед',
      );

      await Future<void>.delayed(const Duration(seconds: 8));
      if (_stopping) return;

      final transcript = await commandEngine.stopAndTranscribe();
      if (transcript.isEmpty) {
        FlutterForegroundTask.sendDataToMain({'event': 'command_empty'});
        await FlutterForegroundTask.updateService(
          notificationTitle: 'JARVIS AI фаъол аст',
          notificationText: 'Калимаи «Ҷарвис»-ро интизор аст',
        );
      } else {
        FlutterForegroundTask.sendDataToMain({
          'event': 'command_text',
          'text': transcript,
        });
        await FlutterForegroundTask.updateService(
          notificationTitle: 'JARVIS AI фармон гирифт',
          notificationText: 'Фармон коркард мешавад...',
        );
      }
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'command_error',
        'message': error.toString(),
      });
    } finally {
      if (identical(_commandEngine, commandEngine)) {
        _commandEngine = null;
        try {
          await commandEngine.dispose();
        } catch (_) {}
      }
      if (!_stopping) {
        try {
          await _startWakeStream();
          await FlutterForegroundTask.updateService(
            notificationTitle: 'JARVIS AI фаъол аст',
            notificationText: 'Калимаи «Ҷарвис»-ро интизор аст',
          );
        } catch (error) {
          FlutterForegroundTask.sendDataToMain({
            'event': 'wake_error',
            'message': error.toString(),
          });
          await FlutterForegroundTask.stopService();
        }
      }
      _handlingWakeWord = false;
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  void onReceiveData(Object data) {
    if (data == 'stop') {
      unawaited(FlutterForegroundTask.stopService());
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'stop') {
      unawaited(FlutterForegroundTask.stopService());
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _stopping = true;
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    final activeCommandEngine = _commandEngine;
    _commandEngine = null;
    try {
      await activeCommandEngine?.dispose();
    } catch (_) {}
    if (_recorder != null) {
      try {
        await _recorder!.stop();
      } catch (_) {}
      await _recorder!.dispose();
      _recorder = null;
    }
    _engine.dispose();
    FlutterForegroundTask.sendDataToMain({'event': 'wake_stopped'});
  }
}
