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
  final JarvisWakeWordEngine _wakeEngine = JarvisWakeWordEngine();
  final TajikSpeechEngine _commandEngine = TajikSpeechEngine();
  AudioRecorder? _wakeRecorder;
  StreamSubscription<Uint8List>? _audioSubscription;
  bool _stopping = false;
  bool _handlingWakeWord = false;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    try {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI',
        notificationText: 'Моделҳои овозӣ омода мешаванд...',
      );
      await _wakeEngine.prepare();
      // The UI already asked for consent and downloaded the 264 MB Tajik ASR
      // model. Keep the recognizer loaded while hands-free mode is enabled.
      await _commandEngine.prepare();

      _wakeRecorder = AudioRecorder();
      if (!await _wakeRecorder!.hasPermission()) {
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
    final recorder = _wakeRecorder;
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
      if (_wakeEngine.acceptPcm16(chunk)) {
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

    try {
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      await _wakeRecorder?.stop();

      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI бедор шуд',
        notificationText: 'Фармонро гӯед...',
      );
      FlutterForegroundTask.sendDataToMain({'event': 'wake_word'});

      // Prevent the wake-word audio from entering the command transcript.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (_stopping) return;

      await _commandEngine.startRecording();
      FlutterForegroundTask.sendDataToMain({'event': 'command_listening'});
      await FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI гӯш мекунад',
        notificationText: 'Фармонро дар давоми 8 сония гӯед',
      );

      await Future<void>.delayed(const Duration(seconds: 8));
      if (_stopping) return;

      final transcript = await _commandEngine.stopAndTranscribe();
      if (transcript.isEmpty) {
        FlutterForegroundTask.sendDataToMain({'event': 'command_empty'});
      } else {
        FlutterForegroundTask.sendDataToMain({
          'event': 'command_text',
          'text': transcript,
        });
      }
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'command_error',
        'message': error.toString(),
      });
      _stopping = true;
      await FlutterForegroundTask.stopService();
    } finally {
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
          _stopping = true;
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
    try {
      await _commandEngine.dispose();
    } catch (_) {}
    if (_wakeRecorder != null) {
      try {
        await _wakeRecorder!.stop();
      } catch (_) {}
      await _wakeRecorder!.dispose();
      _wakeRecorder = null;
    }
    _wakeEngine.dispose();
    FlutterForegroundTask.sendDataToMain({'event': 'wake_stopped'});
  }
}
