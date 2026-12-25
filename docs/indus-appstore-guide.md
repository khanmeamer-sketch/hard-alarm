# Indus Appstore (PhonePe Appstore) Publish Guide — Hard Alarm

Developer Portal: https://developer.phonepeappstore.com/

## Ready Files in This Repo
- **App Icon (512×512 PNG):** `assets/play_store/app_icon_512.png`
- **Feature Graphic (1024×500 PNG):** `assets/play_store/feature_graphic_1024x500.png`
- **APK / AAB Download:** Repo ke **Actions** tab → latest green run → Artifacts → `hard-alarm-release-apk` ya `hard-alarm-release-aab`
- **Privacy Policy:** `docs/privacy-policy.html` (GitHub Settings → Pages mein `/docs` enable karke URL milega)

## Store Listing Copy (Ready to Paste)

### English
- **App Title:** `Hard Alarm: No Snooze & Loud`
- **Short Description (max 200 chars):**
  `Strict loud alarm clock with zero snooze, force max volume lock, strong vibration, and hold-to-stop dismiss. Works 100% offline with no ads.`
- **Category:** Tools / Productivity (Clock & Alarm)
- **Age Rating:** Everyone / All Ages

### Hindi (Indus Indian Language Support ke liye)
- **App Title:** `Hard Alarm: तेज़ अलार्म, नो स्नूज़`
- **Short Description:**
  `ज़्यादा सोने से परेशान? Hard Alarm में नो स्नूज़, फुल मैक्स वॉल्यूम लॉक, तेज़ वाइब्रेशन और होल्ड-टू-स्टॉप बटन है। 100% ऑफ़लाइन और बिना ऐड्स।`

## Step-by-Step Upload
1. **Register Free** at https://developer.phonepeappstore.com/ (Individual account select karein, email verify karein).
2. Dashboard mein **List New App** → **Upload File Directly** select karein.
3. App Details bhar dein (Title, Short/Long Description, Category, Privacy Policy URL).
4. **App Icon** (`assets/play_store/app_icon_512.png`) aur **Feature Graphic** (`assets/play_store/feature_graphic_1024x500.png`) upload karein.
5. **Minimum 2 Screenshots** apne phone mein app install karke Home Screen, Add Alarm, aur Ringing Screen ke screenshot upload karein.
6. **Upload Application** mein `app-release.apk` ya `app-release.aab` upload karein.
   - *(Tip: Public launch se pehle apna keystore generate karke GitHub Secrets mein daalna best hai taaki future updates same signature key se aa sakein!)*
7. **Submit for Review** dabayein — review pass hote hi aapka app Indus / PhonePe Appstore par live ho jayega!
