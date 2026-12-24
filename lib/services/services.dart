import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sweph/sweph.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

late SharedPreferences prefs;
late Database db;
const secure = FlutterSecureStorage();

Future<void> initServices() async {
  prefs = await SharedPreferences.getInstance();
  await Sweph.init();
  tzdata.initializeTimeZones();
  db = await openDatabase(join(await getDatabasesPath(), 'vibe.db'), version: 1,
      onCreate: (d, _) => d.execute('CREATE TABLE p(id TEXT PRIMARY KEY, data TEXT)'));
}

typedef Profile = Map<String, dynamic>;
Future<List<Profile>> loadProfiles() async =>
    (await db.query('p')).map((r) => jsonDecode(r['data'] as String) as Profile).toList();
Future<void> save(Profile p) => db.insert('p', {'id': p['id'], 'data': jsonEncode(p)},
    conflictAlgorithm: ConflictAlgorithm.replace);
String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String nameOf(Profile p) => p['anon'] == true ? 'Anonymous' : p['name'];

const cities = <String, (double, double, String)>{
  'Mumbai': (19.08, 72.88, 'Asia/Kolkata'),
  'Delhi': (28.61, 77.21, 'Asia/Kolkata'),
  'Bengaluru': (12.97, 77.59, 'Asia/Kolkata'),
  'Kolkata': (22.57, 88.36, 'Asia/Kolkata'),
  'Chennai': (13.08, 80.27, 'Asia/Kolkata'),
  'Hyderabad': (17.39, 78.49, 'Asia/Kolkata'),
  'Pune': (18.52, 73.86, 'Asia/Kolkata'),
  'Ahmedabad': (23.02, 72.57, 'Asia/Kolkata'),
  'Jaipur': (26.91, 75.79, 'Asia/Kolkata'),
  'Lucknow': (26.85, 80.95, 'Asia/Kolkata'),
  'Kanpur': (26.45, 80.33, 'Asia/Kolkata'),
  'Nagpur': (21.15, 79.09, 'Asia/Kolkata'),
  'Indore': (22.72, 75.86, 'Asia/Kolkata'),
  'Bhopal': (23.26, 77.41, 'Asia/Kolkata'),
  'Patna': (25.59, 85.14, 'Asia/Kolkata'),
  'Surat': (21.17, 72.83, 'Asia/Kolkata'),
  'Chandigarh': (30.73, 76.78, 'Asia/Kolkata'),
  'Kochi': (9.93, 76.27, 'Asia/Kolkata'),
  'Guwahati': (26.14, 91.74, 'Asia/Kolkata'),
  'Varanasi': (25.32, 82.97, 'Asia/Kolkata'),
  'Dubai': (25.21, 55.27, 'Asia/Dubai'),
  'Singapore': (1.35, 103.82, 'Asia/Singapore'),
  'Kathmandu': (27.72, 85.32, 'Asia/Kathmandu'),
  'Karachi': (24.86, 67.01, 'Asia/Karachi'),
  'Dhaka': (23.81, 90.41, 'Asia/Dhaka'),
  'London': (51.51, -0.13, 'Europe/London'),
  'Paris': (48.86, 2.35, 'Europe/Paris'),
  'New York': (40.71, -74.01, 'America/New_York'),
  'Toronto': (43.65, -79.38, 'America/Toronto'),
  'Chicago': (41.88, -87.63, 'America/Chicago'),
  'Los Angeles': (34.05, -118.24, 'America/Los_Angeles'),
  'Sydney': (-33.87, 151.21, 'Australia/Sydney'),
  'Tokyo': (35.68, 139.69, 'Asia/Tokyo'),
};
const signs = ['Aries','Taurus','Gemini','Cancer','Leo','Virgo','Libra','Scorpio','Sagittarius','Capricorn','Aquarius','Pisces'];
String signOf(double lon) => signs[(lon % 360) ~/ 30];

/// Western (tropical) or Vedic (sidereal Lahiri) chart. [time] is minutes after local midnight.
Map<String, dynamic> chart(DateTime date, int? time, String? city, bool vedic) {
  final c = cities[city];
  // Unknown time: 12:00 UTC. Unknown place: the time is read as UTC.
  var utc = DateTime.utc(date.year, date.month, date.day, time == null ? 12 : 0, time ?? 0);
  if (time != null && c != null) {
    utc = tz.TZDateTime(tz.getLocation(c.$3), date.year, date.month, date.day, 0, time).toUtc();
  }
  Sweph.swe_set_sid_mode(SiderealMode.SE_SIDM_LAHIRI, SiderealModeFlag.SE_SIDBIT_NONE, 0.0, 0.0);
  final jd = Sweph.swe_julday(utc.year, utc.month, utc.day,
      utc.hour + utc.minute / 60, CalendarType.SE_GREG_CAL);
  double lon(HeavenlyBody b) => Sweph.swe_calc_ut(jd, b, vedic ? SwephFlag.SEFLG_MOSEPH | SwephFlag.SEFLG_SIDEREAL : SwephFlag.SEFLG_MOSEPH).longitude;
  final pos = {
    'Sun': lon(HeavenlyBody.SE_SUN), 'Moon': lon(HeavenlyBody.SE_MOON),
    'Mercury': lon(HeavenlyBody.SE_MERCURY), 'Venus': lon(HeavenlyBody.SE_VENUS),
    'Mars': lon(HeavenlyBody.SE_MARS), 'Jupiter': lon(HeavenlyBody.SE_JUPITER),
    'Saturn': lon(HeavenlyBody.SE_SATURN), 'Rahu': lon(HeavenlyBody.SE_TRUE_NODE),
  };
  pos['Ketu'] = (pos['Rahu']! + 180) % 360;
  if (time != null && c != null) {
    pos['Ascendant'] = Sweph.swe_houses(jd, c[0], c[1], Hsys.P).ascmc[0];
    if (vedic) pos['Ascendant'] = (pos['Ascendant']! - Sweph.swe_get_ayanamsa_ut(jd)) % 360;
  }
  final count = [0, 0, 0, 0];
  for (final e in pos.entries) {
    if (e.key != 'Rahu' && e.key != 'Ketu') count[((e.value % 360) ~/ 30) % 4]++;
  }
  final top = count.reduce((a, b) => a > b ? a : b);
  return {
    'zodiac': vedic ? 'sidereal (Lahiri)' : 'tropical',
    if (pos['Ascendant'] != null)
      'wholeSignHouses': {
        for (final e in pos.entries)
          if (e.key != 'Ascendant') e.key: (e.value ~/ 30 - pos['Ascendant']! ~/ 30) % 12 + 1
      },
    'exactTimeKnown': time != null,
    'placeKnown': c != null,
    'dominantElement': ['Fire', 'Earth', 'Air', 'Water'][count.indexOf(top)],
    'positions': pos.map((k, v) => MapEntry(k, '${signOf(v)} ${(v % 30).toStringAsFixed(1)}°')),
  };
}

String get provider => prefs.getString('provider') ?? 'gemini';

Future<String> askAI(String system, List<Map> msgs, {String? key}) async {
  key ??= await secure.read(key: 'key_$provider');
  if (key == null || key.isEmpty) throw 'Add your API key in Settings.';
  final gemini = provider == 'gemini';
  final r = await http.post(
    Uri.parse(gemini
        ? 'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent'
        : 'https://api.anthropic.com/v1/messages'),
    headers: {
      'content-type': 'application/json',
      if (gemini) 'x-goog-api-key': key else 'x-api-key': key,
      if (!gemini) 'anthropic-version': '2023-06-01',
    },
    body: jsonEncode(gemini
        ? {
            'systemInstruction': {'parts': [{'text': system}]},
            'contents': [for (final m in msgs) {
              'role': m['role'] == 'user' ? 'user' : 'model',
              'parts': [{'text': m['text']}]
            }],
          }
        : {
            'model': 'claude-haiku-5-5', 'max_tokens': 1024, 'system': system,
            'messages': [for (final m in msgs) {'role': m['role'], 'content': m['text']}],
          }),
  ).timeout(const Duration(seconds: 60));
  if (r.statusCode != 200) throw 'AI request failed (${r.statusCode}). Check your key or quota.';
  final j = jsonDecode(utf8.decode(r.bodyBytes));
  final List parts = gemini ? j['candidates'][0]['content']['parts'] : j['content'];
  return parts.map((p) => p['text'] ?? '').join().trim();
}

String chartContext(Profile p) =>
    'Name: ${nameOf(p)}\nDOB: ${p['dob']}\nTime of birth: ${p['time'] ?? 'unknown'}\n'
    'Chart (calculated on device, never recalculate): ${jsonEncode(p['chart'])}';
