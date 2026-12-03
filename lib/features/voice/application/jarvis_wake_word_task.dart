import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:record/record.dart';

import 'jarvis_wake_word_engine.dart';

@pragma('vm:entry-point')
void jarvisWakeWordTaskCallback() {
  FlutterForegroundTask.setTaskHandler(JarvisWakeWordTaskHandler());
}

/// Runs only after the user explicitly enables hands-free mode in the app.
class JarvisWakeWordTaskHandler extends TaskHandler {
  final JarvisWakeWordEngine _engine = JarvisWakeWordEngine();
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _audioSubscription;
  bool _stopping = false;
  DateTime _lastWake = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    try {
      FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI',
        notificationText: 'Модели бедоркунӣ омода мешаванд...',
      );
      await _engine.prepare();
      _recorder = AudioRecorder();
      if (!await _recorder!.hasPermission()) {
        throw StateError('Иҷозати микрофон дода нашудааст.');
      }

      final stream = await _recorder!.startStream(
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
          FlutterForegroundTask.updateService(
            notificationTitle: 'JARVIS AI',
            notificationText: 'Хатои микрофон. Барои қатъ кардан ламс кунед.',
          );
        },
      );

      FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI фаъол аст',
        notificationText: 'Калимаи «Ҷарвис»-ро интизор аст',
      );
      FlutterForegroundTask.sendDataToMain({'event': 'wake_ready'});
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'wake_error',
        'message': error.toString(),
      });
      FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI',
        notificationText: 'Оғози гӯшкунӣ ноком шуд. Барномаро кушоед.',
      );
      await FlutterForegroundTask.stopService();
    }
  }

  void _onAudio(Uint8List chunk) {
    if (_stopping) return;
    try {
      if (!_engine.acceptPcm16(chunk)) return;
      final now = DateTime.now();
      if (now.difference(_lastWake).inSeconds < 3) return;
      _lastWake = now;

      FlutterForegroundTask.updateService(
        notificationTitle: 'JARVIS AI бедор шуд',
        notificationText: 'Калимаи «Ҷарвис» шунида шуд',
      );
      FlutterForegroundTask.sendDataToMain({
        'event': 'wake_word',
        'keyword': 'JARVIS',
        'timestamp': now.millisecondsSinceEpoch,
      });
    } catch (error) {
      FlutterForegroundTask.sendDataToMain({
        'event': 'wake_error',
        'message': error.toString(),
      });
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  void onReceiveData(Object data) {
    if (data == 'stop') {
      FlutterForegroundTask.stopService();
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'stop') {
      FlutterForegroundTask.stopService();
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _stopping = true;
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    if (_recorder != null) {
      await _recorder!.stop();
      await _recorder!.dispose();
      _recorder = null;
    }
    _engine.dispose();
    FlutterForegroundTask.sendDataToMain({'event': 'wake_stopped'});
  }
}
