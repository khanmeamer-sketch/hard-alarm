import 'package:flutter/services.dart';
import '../models/alarm_model.dart';

class PermissionStatus {
  final bool notificationsGranted;
  final bool exactAlarmsGranted;
  final bool batteryOptimizationIgnored;
  final bool fullScreenIntentGranted;

  const PermissionStatus({
    this.notificationsGranted = true,
    this.exactAlarmsGranted = true,
    this.batteryOptimizationIgnored = true,
    this.fullScreenIntentGranted = true,
  });

  bool get allGood =>
      notificationsGranted &&
      exactAlarmsGranted &&
      fullScreenIntentGranted;
}

class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  static const MethodChannel _channel =
      MethodChannel('com.hardalarm.hard_alarm/alarms');

  void Function(AlarmItem alarm)? _onAlarmRinging;

  void init({required void Function(AlarmItem alarm) onAlarmRinging}) {
    _onAlarmRinging = onAlarmRinging;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmRinging') {
        final args = call.arguments;
        if (args is Map) {
          final alarm = AlarmItem.fromJson(Map<String, dynamic>.from(args));
          _onAlarmRinging?.call(alarm);
        }
      }
    });
  }

  Future<List<AlarmItem>> loadAlarms() async {
    try {
      final raw = await _channel.invokeMethod<String>('loadAlarms');
      if (raw == null || raw.isEmpty) return [];
      return AlarmItem.decodeList(raw);
    } on MissingPluginException {
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAlarms(List<AlarmItem> alarms) async {
    try {
      await _channel.invokeMethod('saveAlarms', {
        'alarmsJson': AlarmItem.encodeList(alarms),
      });
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> scheduleAlarm(AlarmItem alarm) async {
    try {
      await _channel.invokeMethod('scheduleAlarm', alarm.toJson());
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> cancelAlarm(int id) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'id': id});
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> stopRingingAlarm() async {
    try {
      await _channel.invokeMethod('stopRingingAlarm');
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<AlarmItem?> getActiveRingingAlarm() async {
    try {
      final map = await _channel.invokeMethod<Map>('getActiveRingingAlarm');
      if (map == null) return null;
      return AlarmItem.fromJson(Map<String, dynamic>.from(map));
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> triggerTestAlarm() async {
    try {
      await _channel.invokeMethod('triggerTestAlarm');
    } on MissingPluginException {
      // Simulate ringing in UI if running without native implementation
      _onAlarmRinging?.call(
        const AlarmItem(
          id: 999999,
          hour: 6,
          minute: 30,
          label: 'Test Hard Alarm',
          strictMode: true,
          maxVolume: true,
          vibrate: true,
          holdSeconds: 5,
        ),
      );
    }
  }

  Future<PermissionStatus> getPermissionsStatus() async {
    try {
      final map = await _channel.invokeMethod<Map>('getPermissionsStatus');
      if (map == null) return const PermissionStatus();
      return PermissionStatus(
        notificationsGranted: (map['notificationsGranted'] as bool?) ?? true,
        exactAlarmsGranted: (map['exactAlarmsGranted'] as bool?) ?? true,
        batteryOptimizationIgnored:
            (map['batteryOptimizationIgnored'] as bool?) ?? true,
        fullScreenIntentGranted:
            (map['fullScreenIntentGranted'] as bool?) ?? true,
      );
    } on MissingPluginException {
      return const PermissionStatus();
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _channel.invokeMethod('openBatteryOptimizationSettings');
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }

  Future<void> openFullScreenIntentSettings() async {
    try {
      await _channel.invokeMethod('openFullScreenIntentSettings');
    } on MissingPluginException {
      // Ignore on unsupported platforms
    }
  }
}
