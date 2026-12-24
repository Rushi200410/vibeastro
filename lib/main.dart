import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/services.dart';
import 'theme/app_theme.dart';
import 'widgets/widgets.dart';
part 'screens/onboarding.dart';
part 'screens/home.dart';
part 'screens/add_profile.dart';
part 'screens/chat.dart';
part 'screens/settings.dart';


final tts = FlutterTts();
Future<void> speak(String text) async {
  await tts.stop();
  await tts.setLanguage(prefs.getString('lang') ?? 'en-IN');
  final v = prefs.getString('voice');
  if (v != null) await tts.setVoice(Map<String, String>.from(jsonDecode(v)));
  await tts.setSpeechRate(prefs.getDouble('rate') ?? 0.5);
  await tts.setPitch(prefs.getDouble('pitch') ?? 1.0);
  await tts.speak(text);
}

void buzz() {
  if (prefs.getBool('haptics') ?? true) HapticFeedback.lightImpact();
}

void toast(BuildContext c, Object m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('$m')));
Future<T?> go<T>(BuildContext c, Widget w) =>
    Navigator.push<T>(c, MaterialPageRoute(builder: (_) => w));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initServices();
  MobileAds.instance.initialize();
  runApp(MaterialApp(
    title: 'VibeAstro',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: prefs.getBool('onboarded') == true ? const Home() : const Onboarding(),
  ));
}
