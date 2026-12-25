import 'dart:convert';

class AlarmItem {
  final int id;
  final int hour; // 0-23
  final int minute; // 0-59
  final String label;
  final List<int> days; // 1=Mon ... 7=Sun. Empty means one-time alarm.
  final bool enabled;
  final bool strictMode;
  final bool maxVolume;
  final bool vibrate;
  final int holdSeconds; // Seconds user must press-and-hold to dismiss (no snooze)

  const AlarmItem({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = 'Wake Up!',
    this.days = const [],
    this.enabled = true,
    this.strictMode = true,
    this.maxVolume = true,
    this.vibrate = true,
    this.holdSeconds = 10,
  });

  AlarmItem copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    List<int>? days,
    bool? enabled,
    bool? strictMode,
    bool? maxVolume,
    bool? vibrate,
    int? holdSeconds,
  }) {
    return AlarmItem(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      days: days ?? this.days,
      enabled: enabled ?? this.enabled,
      strictMode: strictMode ?? this.strictMode,
      maxVolume: maxVolume ?? this.maxVolume,
      vibrate: vibrate ?? this.vibrate,
      holdSeconds: holdSeconds ?? this.holdSeconds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'label': label,
      'days': days,
      'enabled': enabled,
      'strictMode': strictMode,
      'maxVolume': maxVolume,
      'vibrate': vibrate,
      'holdSeconds': holdSeconds,
    };
  }

  factory AlarmItem.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'];
    return AlarmItem(
      id: (json['id'] as num).toInt(),
      hour: (json['hour'] as num).toInt(),
      minute: (json['minute'] as num).toInt(),
      label: (json['label'] as String?) ?? 'Wake Up!',
      days: rawDays is List
          ? rawDays.map((e) => (e as num).toInt()).toList()
          : const [],
      enabled: (json['enabled'] as bool?) ?? true,
      strictMode: (json['strictMode'] as bool?) ?? true,
      maxVolume: (json['maxVolume'] as bool?) ?? true,
      vibrate: (json['vibrate'] as bool?) ?? true,
      holdSeconds: (json['holdSeconds'] as num?)?.toInt() ?? 10,
    );
  }

  static String encodeList(List<AlarmItem> alarms) {
    return jsonEncode(alarms.map((a) => a.toJson()).toList());
  }

  static List<AlarmItem> decodeList(String raw) {
    if (raw.trim().isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((m) => AlarmItem.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  String get formattedTime12Hour {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m';
  }

  String get amPm => hour >= 12 ? 'PM' : 'AM';

  String get repeatSummary {
    if (days.isEmpty) return 'Once';
    final sorted = [...days]..sort();
    if (sorted.length == 7) return 'Every day';
    if (sorted.length == 5 &&
        sorted.contains(1) &&
        sorted.contains(2) &&
        sorted.contains(3) &&
        sorted.contains(4) &&
        sorted.contains(5)) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted.contains(6) && sorted.contains(7)) {
      return 'Weekends';
    }
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return sorted.map((d) => names[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }

  DateTime? nextTriggerTime([DateTime? from]) {
    if (!enabled) return null;
    final now = from ?? DateTime.now();
    var candidate = DateTime(now.year, now.month, now.day, hour, minute);

    if (days.isEmpty) {
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    for (int i = 0; i < 8; i++) {
      final check = candidate.add(Duration(days: i));
      if (days.contains(check.weekday) && check.isAfter(now)) {
        return check;
      }
    }
    return null;
  }
}
