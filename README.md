# Hard Alarm

A strict, loud, zero-snooze alarm clock app built with **Flutter** and a native **Android (Kotlin)** alarm engine — ready for Google Play Store publishing.

## Features
- **No Snooze / Strict Mode**: Snooze is disabled, back button & volume-down are blocked while ringing.
- **Force Max Loud Volume**: Raises `STREAM_ALARM` to 100% and locks it every second in strict mode.
- **Hold-to-Stop Dismiss**: Press and hold the stop button continuously (5s / 10s / 15s / 20s) to turn off the alarm.
- **Strong Vibration**: Continuous looping vibration while ringing.
- **Reliable Native Engine**: Uses `AlarmManager.setAlarmClock`, foreground service (`mediaPlayback`), partial `WakeLock`, full-screen lock-screen alerts, and `BOOT_COMPLETED` rescheduling.
- **100% Offline & Private**: Zero ads, zero analytics, zero cloud tracking.

## Project Structure
- `lib/models/alarm_model.dart` — Alarm data model & next-trigger calculation
- `lib/services/alarm_service.dart` — `MethodChannel` bridge to native Android
- `lib/screens/home_screen.dart` — Live clock, next alarm countdown, permissions card, alarm list
- `lib/screens/alarm_edit_screen.dart` — Create/edit alarm with strict mode & max volume settings
- `lib/screens/ringing_screen.dart` — Full-screen urgent ringing UI with hold-to-stop
- `android/app/src/main/kotlin/com/hardalarm/hard_alarm/` — `AlarmScheduler.kt`, `AlarmReceiver.kt`, `AlarmService.kt`, `MainActivity.kt`
- `.github/workflows/build_android.yml` — Automated GitHub Actions build for release **APK** and **AAB**
- `assets/play_store/` — Play Store app icon & feature graphic
- `docs/play-store-listing.md` — Store title, descriptions & release checklist
- `docs/privacy-policy.html` — Ready-to-host Privacy Policy page (enable GitHub Pages on `/docs`)

## Automated Builds (GitHub Actions)
Every push to `main` runs `flutter analyze`, `flutter test`, and builds:
- `hard-alarm-release-apk` (`app-release.apk`)
- `hard-alarm-release-aab` (`app-release.aab` for Google Play Store)
