import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/alarm_model.dart';
import '../services/alarm_service.dart';

class RingingScreen extends StatefulWidget {
  final AlarmItem alarm;
  final VoidCallback onDismissed;

  const RingingScreen({
    super.key,
    required this.alarm,
    required this.onDismissed,
  });

  @override
  State<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends State<RingingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  Timer? _clockTimer;
  Timer? _holdTimer;
  DateTime _now = DateTime.now();

  double _holdProgress = 0.0;
  bool _isHolding = false;
  bool _isStopping = false;

  int get _requiredSeconds => widget.alarm.strictMode
      ? widget.alarm.holdSeconds.clamp(3, 30)
      : 2;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _clockTimer?.cancel();
    _holdTimer?.cancel();
    super.dispose();
  }

  void _startHold() {
    if (_isStopping) return;
    _holdTimer?.cancel();
    setState(() {
      _isHolding = true;
    });

    const tickMs = 50;
    final totalMs = _requiredSeconds * 1000;
    _holdTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _holdProgress += tickMs / totalMs;
        if (_holdProgress >= 1.0) {
          _holdProgress = 1.0;
          timer.cancel();
          _stopAlarm();
        }
      });
    });
  }

  void _cancelHold() {
    if (_isStopping) return;
    _holdTimer?.cancel();
    setState(() {
      _isHolding = false;
      _holdProgress = 0.0;
    });
  }

  Future<void> _stopAlarm() async {
    if (_isStopping) return;
    setState(() => _isStopping = true);
    await AlarmService.instance.stopRingingAlarm();
    if (mounted) {
      widget.onDismissed();
    }
  }

  String _formatNow() {
    final h = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final m = _now.minute.toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m';
  }

  @override
  Widget build(BuildContext context) {
    final remaining = ((_requiredSeconds * (1 - _holdProgress))).ceil();
    final amPm = _now.hour >= 12 ? 'PM' : 'AM';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0606),
        body: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final t = _pulseController.value;
            return Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 1.0 + (t * 0.25),
                  colors: [
                    Color.lerp(
                      const Color(0xFF5A1109),
                      const Color(0xFF8F1C0E),
                      t,
                    )!,
                    const Color(0xFF0A0606),
                  ],
                ),
              ),
              child: child,
            );
          },
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top status badges
                  Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_rounded,
                              color: Color(0xFFFF6E6E),
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.alarm.strictMode
                                  ? 'NO SNOOZE • STRICT MODE'
                                  : 'HARD ALARM',
                              style: const TextStyle(
                                color: Color(0xFFFFB4B4),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.alarm.maxVolume) ...[
                        const SizedBox(height: 10),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              color: Color(0xFFFF9F43),
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'MAX VOLUME LOCKED',
                              style: TextStyle(
                                color: Color(0xFFFFBE76),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),

                  // Center time & label
                  Column(
                    children: [
                      ScaleTransition(
                        scale: Tween<double>(begin: 0.94, end: 1.06).animate(
                          CurvedAnimation(
                            parent: _pulseController,
                            curve: Curves.easeInOut,
                          ),
                        ),
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFF3B30).withValues(alpha: 0.2),
                            border: Border.all(
                              color: const Color(0xFFFF5E57),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.alarm_on_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            _formatNow(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 78,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            amPm,
                            style: const TextStyle(
                              color: Color(0xFFFF9F43),
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        widget.alarm.label.isEmpty
                            ? 'Wake Up!'
                            : widget.alarm.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isHolding
                            ? 'Keep holding for ${remaining}s...'
                            : 'Hold button for ${_requiredSeconds}s to stop alarm',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isHolding
                              ? const Color(0xFFFFBE76)
                              : Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  // Press & Hold to Stop button (NO SNOOZE!)
                  Column(
                    children: [
                      GestureDetector(
                        onTapDown: (_) => _startHold(),
                        onTapUp: (_) => _cancelHold(),
                        onTapCancel: _cancelHold,
                        child: SizedBox(
                          width: 176,
                          height: 176,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 176,
                                height: 176,
                                child: CircularProgressIndicator(
                                  value: _holdProgress,
                                  strokeWidth: 10,
                                  backgroundColor: Colors.white12,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    Color(0xFFFF9F43),
                                  ),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                width: _isHolding ? 138 : 148,
                                height: _isHolding ? 138 : 148,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: _isHolding
                                        ? [
                                            const Color(0xFFFF6A00),
                                            const Color(0xFFFF3B30),
                                          ]
                                        : [
                                            const Color(0xFFFF3B30),
                                            const Color(0xFFC01F17),
                                          ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF3B30)
                                          .withValues(alpha: 0.45),
                                      blurRadius: _isHolding ? 36 : 24,
                                      spreadRadius: _isHolding ? 6 : 2,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.pan_tool_alt_rounded,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _isHolding ? 'HOLDING...' : 'HOLD TO STOP',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Snooze is disabled on Hard Alarm',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
