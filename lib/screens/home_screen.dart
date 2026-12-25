import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';
import 'alarm_edit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<AlarmItem> _alarms = [];
  PermissionStatus _permissions = const PermissionStatus();
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    _initData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _initData() async {
    final alarms = await AlarmService.instance.loadAlarms();
    final perms = await AlarmService.instance.getPermissionsStatus();
    if (!mounted) return;
    setState(() {
      _alarms = alarms..sort(_compareAlarms);
      _permissions = perms;
      _loading = false;
    });
  }

  Future<void> _refreshPermissions() async {
    final perms = await AlarmService.instance.getPermissionsStatus();
    if (mounted) {
      setState(() => _permissions = perms);
    }
  }

  int _compareAlarms(AlarmItem a, AlarmItem b) {
    final aMins = a.hour * 60 + a.minute;
    final bMins = b.hour * 60 + b.minute;
    return aMins.compareTo(bMins);
  }

  Future<void> _persistAlarms() async {
    await AlarmService.instance.saveAlarms(_alarms);
  }

  Future<void> _openAddOrEdit([AlarmItem? existing]) async {
    final result = await Navigator.of(context).push<AlarmItem>(
      MaterialPageRoute(
        builder: (_) => AlarmEditScreen(existing: existing),
      ),
    );
    if (result == null) return;

    setState(() {
      final index = _alarms.indexWhere((a) => a.id == result.id);
      if (index >= 0) {
        _alarms[index] = result;
      } else {
        _alarms.add(result);
      }
      _alarms.sort(_compareAlarms);
    });
    await _persistAlarms();
    await AlarmService.instance.scheduleAlarm(result);
    _showCountdownSnack(result);
  }

  Future<void> _toggleAlarm(AlarmItem alarm, bool enabled) async {
    final updated = alarm.copyWith(enabled: enabled);
    setState(() {
      final idx = _alarms.indexWhere((a) => a.id == alarm.id);
      if (idx >= 0) _alarms[idx] = updated;
    });
    await _persistAlarms();
    if (enabled) {
      await AlarmService.instance.scheduleAlarm(updated);
      _showCountdownSnack(updated);
    } else {
      await AlarmService.instance.cancelAlarm(updated.id);
    }
  }

  Future<void> _deleteAlarm(AlarmItem alarm) async {
    setState(() {
      _alarms.removeWhere((a) => a.id == alarm.id);
    });
    await _persistAlarms();
    await AlarmService.instance.cancelAlarm(alarm.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted "${alarm.label}"'),
          backgroundColor: const Color(0xFF1F2430),
        ),
      );
    }
  }

  void _showCountdownSnack(AlarmItem alarm) {
    final next = alarm.nextTriggerTime();
    if (next == null || !mounted) return;
    final diff = next.difference(DateTime.now());
    final text = _formatDuration(diff);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Hard Alarm set for $text from now'),
        backgroundColor: const Color(0xFF1F2430),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inSeconds < 60) return 'less than a minute';
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    final parts = <String>[];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (mins > 0) parts.add('${mins}m');
    return parts.join(' ');
  }

  AlarmItem? get _nextAlarm {
    AlarmItem? best;
    DateTime? bestTime;
    for (final a in _alarms) {
      final t = a.nextTriggerTime(_now);
      if (t != null && (bestTime == null || t.isBefore(bestTime))) {
        bestTime = t;
        best = a;
      }
    }
    return best;
  }

  String _formatCurrentClock() {
    final h = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final m = _now.minute.toString().padLeft(2, '0');
    final s = _now.second.toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextAlarm;
    final nextTime = next?.nextTriggerTime(_now);
    final amPm = _now.hour >= 12 ? 'PM' : 'AM';

    return Scaffold(
      backgroundColor: const Color(0xFF0B0D12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0D12),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.alarm_on_rounded,
                color: Color(0xFFFF6A00),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'HARD ALARM',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => AlarmService.instance.triggerTestAlarm(),
            icon: const Icon(Icons.volume_up_rounded,
                color: Color(0xFFFF9F43), size: 18),
            label: const Text(
              'TEST',
              style: TextStyle(
                color: Color(0xFFFF9F43),
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddOrEdit(),
        backgroundColor: const Color(0xFFFF6A00),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'ADD ALARM',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.8),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF6A00)),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                // Live clock hero card
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A1412), Color(0xFF11141C)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFF6A00).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            _formatCurrentClock(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            amPm,
                            style: const TextStyle(
                              color: Color(0xFFFF6A00),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            next != null
                                ? Icons.notifications_active_rounded
                                : Icons.bedtime_rounded,
                            color: next != null
                                ? const Color(0xFFFF9F43)
                                : Colors.white38,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              next != null && nextTime != null
                                  ? 'Next alarm in ${_formatDuration(nextTime.difference(_now))} • ${next.formattedTime12Hour} ${next.amPm}'
                                  : 'No active alarm scheduled',
                              style: TextStyle(
                                color: next != null
                                    ? const Color(0xFFFFBE76)
                                    : Colors.white54,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Permission warning banner if needed
                if (!_permissions.allGood ||
                    !_permissions.batteryOptimizationIgnored) ...[
                  const SizedBox(height: 14),
                  _buildPermissionsCard(),
                ],

                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'YOUR ALARMS (${_alarms.length})',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Text(
                      'No Snooze Mode',
                      style: TextStyle(
                        color: Color(0xFFFF6E6E),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (_alarms.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 48, horizontal: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF151922),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.alarm_add_rounded,
                          color: Colors.white24,
                          size: 56,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No alarms yet',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Tap "ADD ALARM" to create a strict, loud alarm that won\'t let you oversleep.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else
                  ..._alarms.map(_buildAlarmCard),
              ],
            ),
    );
  }

  Widget _buildPermissionsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF23160E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFF9F43).withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.shield_outlined, color: Color(0xFFFF9F43), size: 18),
              SizedBox(width: 8),
              Text(
                'Enable reliable alarm permissions',
                style: TextStyle(
                  color: Color(0xFFFFD099),
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!_permissions.notificationsGranted)
                _permButton(
                  'Notifications',
                  () async {
                    await AlarmService.instance.requestNotificationPermission();
                    await Future.delayed(const Duration(milliseconds: 500));
                    _refreshPermissions();
                  },
                ),
              if (!_permissions.exactAlarmsGranted)
                _permButton(
                  'Exact Alarms',
                  () => AlarmService.instance.openExactAlarmSettings(),
                ),
              if (!_permissions.fullScreenIntentGranted)
                _permButton(
                  'Lock Screen Alert',
                  () => AlarmService.instance.openFullScreenIntentSettings(),
                ),
              if (!_permissions.batteryOptimizationIgnored)
                _permButton(
                  'Unrestricted Battery',
                  () => AlarmService.instance.openBatteryOptimizationSettings(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _permButton(String label, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFFFBE76),
        side: const BorderSide(color: Color(0xFFFF9F43)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildAlarmCard(AlarmItem alarm) {
    final activeColor =
        alarm.enabled ? Colors.white : Colors.white.withValues(alpha: 0.35);

    return Dismissible(
      key: ValueKey(alarm.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteAlarm(alarm),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: const Color(0xFF9B1C1C),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF151922),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: alarm.enabled
                ? const Color(0xFFFF6A00).withValues(alpha: 0.35)
                : Colors.white10,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openAddOrEdit(alarm),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            alarm.formattedTime12Hour,
                            style: TextStyle(
                              color: activeColor,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            alarm.amPm,
                            style: TextStyle(
                              color: alarm.enabled
                                  ? const Color(0xFFFF6A00)
                                  : Colors.white30,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: alarm.enabled,
                      onChanged: (v) => _toggleAlarm(alarm, v),
                      activeThumbColor: const Color(0xFFFF6A00),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${alarm.label} • ${alarm.repeatSummary}',
                  style: TextStyle(
                    color: alarm.enabled ? Colors.white70 : Colors.white30,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (alarm.strictMode)
                      _badge(
                        Icons.lock_rounded,
                        'NO SNOOZE • ${alarm.holdSeconds}s HOLD',
                        const Color(0xFFFF3B30),
                      ),
                    if (alarm.maxVolume)
                      _badge(
                        Icons.volume_up_rounded,
                        'MAX VOLUME',
                        const Color(0xFFFF6A00),
                      ),
                    if (alarm.vibrate)
                      _badge(
                        Icons.vibration_rounded,
                        'VIBRATE',
                        const Color(0xFFFF9F43),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
