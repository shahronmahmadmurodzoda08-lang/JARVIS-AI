import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';

import 'jarvis_wake_word_task.dart';

class JarvisWakeWordService {
  static void initialize() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'jarvis_voice_wake',
        channelName: 'JARVIS Voice Assistant',
        channelDescription:
            'Огоҳинома ҳангоми фаъол будани шунидани калимаи бедоркунанда',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(60000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  static Future<bool> get isRunning =>
      FlutterForegroundTask.isRunningService;

  /// Must be called from a visible screen after the user opts in.
  static Future<ServiceRequestResult> start() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Гӯшкунии доимӣ ҳоло танҳо барои Android аст.');
    }

    final microphone = await Permission.microphone.request();
    if (!microphone.isGranted) {
      throw StateError('Барои JARVIS иҷозати микрофон лозим аст.');
    }

    final notification =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notification != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    final result = await FlutterForegroundTask.startService(
      serviceId: 7042,
      serviceTypes: const [ForegroundServiceTypes.microphone],
      notificationTitle: 'JARVIS AI',
      notificationText: 'Калимаи «Ҷарвис»-ро интизор аст',
      notificationButtons: const [
        NotificationButton(id: 'stop', text: 'Хомӯш'),
      ],
      notificationInitialRoute: '/',
      callback: jarvisWakeWordTaskCallback,
    );
    if (result is ServiceRequestFailure) {
      throw StateError(result.error.toString());
    }
    return result;
  }

  static Future<ServiceRequestResult> stop() {
    return FlutterForegroundTask.stopService();
  }
}
