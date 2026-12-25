import 'package:material_ui/material_ui.dart';
import 'models/alarm_model.dart';
import 'screens/home_screen.dart';
import 'screens/ringing_screen.dart';
import 'services/alarm_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HardAlarmApp());
}

class HardAlarmApp extends StatefulWidget {
  const HardAlarmApp({super.key});

  @override
  State<HardAlarmApp> createState() => _HardAlarmAppState();
}

class _HardAlarmAppState extends State<HardAlarmApp> {
  AlarmItem? _ringingAlarm;

  @override
  void initState() {
    super.initState();
    AlarmService.instance.init(
      onAlarmRinging: (alarm) {
        if (mounted) {
          setState(() => _ringingAlarm = alarm);
        }
      },
    );
    _checkActiveRinging();
  }

  Future<void> _checkActiveRinging() async {
    final active = await AlarmService.instance.getActiveRingingAlarm();
    if (active != null && mounted) {
      setState(() => _ringingAlarm = active);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hard Alarm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0D12),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF6A00),
          secondary: Color(0xFFFF3B30),
          surface: Color(0xFF151922),
        ),
      ),
      home: _ringingAlarm != null
          ? RingingScreen(
              alarm: _ringingAlarm!,
              onDismissed: () => setState(() => _ringingAlarm = null),
            )
          : const HomeScreen(),
    );
  }
}
