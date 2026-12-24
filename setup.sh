#!/bin/sh
# Run once inside this folder. Generates android/, ios/ and pubspec.yaml.
set -e
flutter create --project-name vibeastro --org com.kaizencoders --platforms android,ios .
flutter pub add sweph sqflite path path_provider flutter_secure_storage shared_preferences \
  http flutter_tts url_launcher google_mobile_ads share_plus 'file_picker:^11.0.0' google_fonts timezone
rm -f test/widget_test.dart
python3 - <<'PY'
import re, pathlib
m = pathlib.Path('android/app/src/main/AndroidManifest.xml'); s = m.read_text()
if 'APPLICATION_ID' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application android:allowBackup="false"', 1)
    s = s.replace('</application>', '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="ca-app-pub-3940256099942544~3347511713"/>\n    </application>')
    s = s.replace('<queries>', '<queries>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>')
    m.write_text(s)
p = pathlib.Path('ios/Runner/Info.plist'); s = p.read_text()
if 'GADApplicationIdentifier' not in s:
    i = s.rindex('</dict>')
    s = s[:i] + '<key>GADApplicationIdentifier</key><string>ca-app-pub-3940256099942544~1458002511</string>\n<key>LSApplicationQueriesSchemes</key><array><string>https</string></array>\n' + s[i:]
    p.write_text(s)
PY
