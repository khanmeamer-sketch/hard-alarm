import 'package:material_ui/material_ui.dart';
import '../models/alarm_model.dart';

class AlarmEditScreen extends StatefulWidget {
  final AlarmItem? existing;

  const AlarmEditScreen({super.key, this.existing});

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late int _hour;
  late int _minute;
  late TextEditingController _labelController;
  late Set<int> _selectedDays;
  late bool _strictMode;
  late bool _maxVolume;
  late bool _vibrate;
  late int _holdSeconds;

  static const _dayLabels = [
    (1, 'M'),
    (2, 'T'),
    (3, 'W'),
    (4, 'T'),
    (5, 'F'),
    (6, 'S'),
    (7, 'S'),
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().add(const Duration(minutes: 5));
    final e = widget.existing;
    _hour = e?.hour ?? now.hour;
    _minute = e?.minute ?? now.minute;
    _labelController = TextEditingController(text: e?.label ?? 'Wake Up!');
    _selectedDays = {...(e?.days ?? const <int>[])};
    _strictMode = e?.strictMode ?? true;
    _maxVolume = e?.maxVolume ?? true;
    _vibrate = e?.vibrate ?? true;
    _holdSeconds = e?.holdSeconds ?? 10;
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFF6A00),
              onPrimary: Colors.white,
              surface: Color(0xFF161A22),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _hour = picked.hour;
        _minute = picked.minute;
      });
    }
  }

  void _save() {
    final id = widget.existing?.id ??
        (DateTime.now().millisecondsSinceEpoch % 100000000);
    final label = _labelController.text.trim();
    final alarm = AlarmItem(
      id: id,
      hour: _hour,
      minute: _minute,
      label: label.isEmpty ? 'Wake Up!' : label,
      days: (_selectedDays.toList()..sort()),
      enabled: true,
      strictMode: _strictMode,
      maxVolume: _maxVolume,
      vibrate: _vibrate,
      holdSeconds: _holdSeconds,
    );
    Navigator.of(context).pop(alarm);
  }

  @override
  Widget build(BuildContext context) {
    final displayHour = _hour % 12 == 0 ? 12 : _hour % 12;
    final displayMinute = _minute.toString().padLeft(2, '0');
    final amPm = _hour >= 12 ? 'PM' : 'AM';

    return Scaffold(
      backgroundColor: const Color(0xFF0B0D12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0D12),
        foregroundColor: Colors.white,
        title: Text(
          widget.existing == null ? 'New Hard Alarm' : 'Edit Hard Alarm',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text(
              'SAVE',
              style: TextStyle(
                color: Color(0xFFFF6A00),
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Big tappable time card
          InkWell(
            onTap: _pickTime,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
              decoration: BoxDecoration(
                color: const Color(0xFF151922),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFFF6A00).withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${displayHour.toString().padLeft(2, '0')}:$displayMinute',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        amPm,
                        style: const TextStyle(
                          color: Color(0xFFFF6A00),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.touch_app_rounded,
                          size: 16, color: Colors.white54),
                      SizedBox(width: 6),
                      Text(
                        'Tap to change time',
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Label field
          const Text(
            'ALARM LABEL',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _labelController,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF151922),
              hintText: 'e.g. Gym, Study, Office...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.label_outline_rounded,
                  color: Color(0xFFFF6A00)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Repeat days
          const Text(
            'REPEAT DAYS',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _dayLabels.map((entry) {
              final day = entry.$1;
              final text = entry.$2;
              final selected = _selectedDays.contains(day);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selectedDays.remove(day);
                    } else {
                      _selectedDays.add(day);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? const Color(0xFFFF6A00)
                        : const Color(0xFF151922),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFFFF8C3A)
                          : Colors.white12,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white60,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // Strict mode & loud settings
          const Text(
            'HARD ALARM RULES',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF151922),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  value: _strictMode,
                  onChanged: (v) => setState(() => _strictMode = v),
                  activeThumbColor: const Color(0xFFFF3B30),
                  secondary: const Icon(Icons.lock_rounded,
                      color: Color(0xFFFF3B30)),
                  title: const Text(
                    'Strict Mode (No Snooze)',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Disables snooze & back button; locks volume up',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                SwitchListTile(
                  value: _maxVolume,
                  onChanged: (v) => setState(() => _maxVolume = v),
                  activeThumbColor: const Color(0xFFFF6A00),
                  secondary: const Icon(Icons.volume_up_rounded,
                      color: Color(0xFFFF6A00)),
                  title: const Text(
                    'Force Max Loud Volume',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Raises alarm volume to 100% automatically',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                const Divider(height: 1, color: Colors.white10),
                SwitchListTile(
                  value: _vibrate,
                  onChanged: (v) => setState(() => _vibrate = v),
                  activeThumbColor: const Color(0xFFFF6A00),
                  secondary: const Icon(Icons.vibration_rounded,
                      color: Color(0xFFFF9F43)),
                  title: const Text(
                    'Strong Vibration',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Continuous vibration pattern while ringing',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                if (_strictMode) ...[
                  const Divider(height: 1, color: Colors.white10),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hold-to-Stop Duration',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Seconds you must continuously hold the stop button',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [5, 10, 15, 20].map((sec) {
                            final selected = _holdSeconds == sec;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: ChoiceChip(
                                  label: Text('${sec}s'),
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _holdSeconds = sec),
                                  selectedColor: const Color(0xFFFF6A00),
                                  backgroundColor: const Color(0xFF0B0D12),
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  side: BorderSide(
                                    color: selected
                                        ? const Color(0xFFFF8C3A)
                                        : Colors.white12,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),

          SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6A00),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.alarm_add_rounded),
              label: const Text(
                'SAVE HARD ALARM',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
