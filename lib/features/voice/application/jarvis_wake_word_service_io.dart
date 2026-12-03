import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';

import 'jarvis_wake_word_task.dart';

class JarvisWakeWordServiceImpl {
  static void initialize() {
    if (!Platform.isAndroid) return;
    FlutterForegroundTask.initCommunicationPort();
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

  /// Must be called from a visible Android activity after explicit user opt-in.
  static Future<void> start() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Гӯшкунии доимӣ ҳоло танҳо барои Android аст.');
    }

    final microphone = await Permission.microphone.request();
    if (!microphone.isGranted) {
      throw StateError('Барои JARVIS иҷозати микрофон лозим аст.');
    }

    var notification =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notification != NotificationPermission.granted) {
      notification = await FlutterForegroundTask.requestNotificationPermission();
    }
    if (notification != NotificationPermission.granted) {
      throw StateError('Барои нишон додани огоҳиномаи хизмати JARVIS иҷозат лозим аст.');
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
  }

  static Future<void> stop() async {
    final result = await FlutterForegroundTask.stopService();
    if (result is ServiceRequestFailure) {
      throw StateError(result.error.toString());
    }
  }

  static void addTaskDataCallback(void Function(Object data) callback) {
    FlutterForegroundTask.addTaskDataCallback(callback);
  }

  static void removeTaskDataCallback(void Function(Object data) callback) {
    FlutterForegroundTask.removeTaskDataCallback(callback);
  }
}
