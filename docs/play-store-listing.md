# Google Play Store Listing — Hard Alarm

## App Title (max 30 chars)
`Hard Alarm: No Snooze & Loud`

## Short Description (max 80 chars)
`Strict loud alarm clock with zero snooze, max volume lock & hold-to-stop.`

## Full Description
Struggling with oversleeping or hitting snooze without realizing it? **Hard Alarm** is built to wake you up — no excuses.

### Key Features
- **No Snooze / Strict Mode:** Snooze is completely disabled so you can't accidentally silence your alarm and go back to sleep.
- **Force Max Loud Volume:** Automatically raises your device's alarm volume to 100% and keeps it locked during strict alarms.
- **Hold-to-Stop Dismiss:** Requires a continuous press-and-hold (5s, 10s, 15s, or 20s) to turn off the alarm — preventing accidental taps.
- **Strong Vibration:** Continuous vibration pattern alongside your loudest alarm tone.
- **Reliable Background Alarms:** Built with Android `AlarmManager.setAlarmClock`, full-screen lock-screen alerts, and automatic rescheduling after phone reboot.
- **100% Offline & Private:** Zero ads, zero tracking, zero internet required. All alarms stay locally on your phone.
- **Dark OLED-Friendly UI:** High-contrast dark theme that's easy on the eyes at night.

## Category & Tags
- **Category:** Productivity / Tools (Clock & Alarm)
- **Content Rating:** Everyone
- **Ads:** No ads
- **Data Safety:** No data collected, no data shared

## Assets Included in This Repo
- App Icon: `assets/play_store/app_icon.jpg` *(resize/export to 512×512 PNG for Play Console)*
- Feature Graphic: `assets/play_store/feature_graphic.jpg` *(resize/export to 1024×500 PNG/JPG for Play Console)*
- Privacy Policy: `docs/privacy-policy.html` *(enable GitHub Pages on `/docs` folder to get a public HTTPS URL!)*

## Play Console Release Checklist
1. Create a Google Play Console developer account ($25 USD one-time fee) and complete identity verification.
2. Generate your upload keystore (`upload-keystore.jks`) locally and add secrets in GitHub repo Settings → Secrets → Actions:
   - `ANDROID_KEYSTORE_BASE64`
   - `ANDROID_KEY_ALIAS`
   - `ANDROID_KEY_PASSWORD`
   - `ANDROID_STORE_PASSWORD`
3. Trigger the **Build Hard Alarm (APK & AAB)** workflow on GitHub Actions and download `hard-alarm-release-aab` (`app-release.aab`).
4. In Play Console:
   - Create app → **Hard Alarm** (`com.hardalarm.hard_alarm`).
   - Upload `app-release.aab` to **Closed Testing** (Google requires 12 testers opted in for 14 days on new personal accounts).
   - Declare `USE_EXACT_ALARM` & `USE_FULL_SCREEN_INTENT` as **Alarm Clock core functionality**.
   - Fill out Data Safety ("No data collected"), Content Rating, Store Listing, and Privacy Policy URL.
   - After 14-day closed test, apply for Production access and publish!
