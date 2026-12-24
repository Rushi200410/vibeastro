part of '../main.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final key = TextEditingController();
  List<String> langs = [];
  List<Map<String, String>> voices = [];
  @override
  void initState() {
    super.initState();
    loadKey();
    loadVoices();
  }

  Future<void> loadKey() async => key.text = await secure.read(key: 'key_$provider') ?? '';
  Future<void> loadVoices() async {
    final l = List<String>.from(await tts.getLanguages)..sort();
    final v = [for (final m in await tts.getVoices as List)
      {'name': '${m['name']}', 'locale': '${m['locale']}'}];
    if (mounted) setState(() { langs = l; voices = v; });
  }

  Widget slider(String k, double def, double min, double max) => ListTile(
        title: Text(k == 'rate' ? 'Speed' : 'Pitch'),
        subtitle: Slider(value: prefs.getDouble(k) ?? def, min: min, max: max,
            onChanged: (v) => setState(() => prefs.setDouble(k, v))),
      );

  @override
  Widget build(BuildContext context) {
    final lang = prefs.getString('lang') ?? 'en-IN';
    final mine = voices.where((v) => v['locale'] == lang).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'gemini', label: Text('Gemini (free tier)')),
            ButtonSegment(value: 'claude', label: Text('Claude'))],
          selected: {provider},
          onSelectionChanged: (s) async {
            await prefs.setString('provider', s.first);
            await loadKey();
            setState(() {});
          },
        ),
        TextButton(
          onPressed: () => launchUrl(Uri.parse(provider == 'gemini'
              ? 'https://aistudio.google.com/apikey'
              : 'https://console.anthropic.com/settings/keys'), mode: LaunchMode.externalApplication),
          child: Text(provider == 'gemini' ? 'Get Free Gemini API Key' : 'Get Claude API Key'),
        ),
        TextField(controller: key, obscureText: true,
            decoration: const InputDecoration(labelText: 'API key')),
        OutlinedButton(
          onPressed: () async {
            try {
              await askAI('Reply OK.', [{'role': 'user', 'text': 'OK?'}], key: key.text.trim());
              if (context.mounted) toast(context, 'Connected');
            } catch (e) {
              if (context.mounted) toast(context, e);
            }
          },
          child: const Text('Test connection'),
        ),
        FilledButton(
          onPressed: () async {
            await secure.write(key: 'key_$provider', value: key.text.trim());
            if (context.mounted) toast(context, 'Key saved');
          },
          child: const Text('Save key (empty removes it)'),
        ),
        const Divider(),
        if (langs.isNotEmpty) DropdownButton<String>(
          isExpanded: true,
          value: langs.contains(lang) ? lang : null,
          hint: const Text('Language / accent'),
          items: [for (final l in langs) DropdownMenuItem(value: l, child: Text(l))],
          onChanged: (l) => setState(() { prefs.setString('lang', l!); prefs.remove('voice'); }),
        ),
        if (mine.isNotEmpty) DropdownButton<String>(
          isExpanded: true,
          hint: const Text('Choose voice'),
          value: mine.map(jsonEncode).contains(prefs.getString('voice')) ? prefs.getString('voice') : null,
          items: [for (final v in mine) DropdownMenuItem(value: jsonEncode(v), child: Text(v['name']!))],
          onChanged: (v) => setState(() => prefs.setString('voice', v!)),
        ),
        slider('rate', 0.5, 0.1, 1),
        slider('pitch', 1, 0.5, 2),
        TextButton(onPressed: () => speak('The stars say hello.'), child: const Text('Preview voice')),
        SwitchListTile(title: const Text('Haptics'), value: prefs.getBool('haptics') ?? true,
            onChanged: (v) => setState(() => prefs.setBool('haptics', v))),
        TextButton(
          onPressed: () async {
            await prefs.setBool('onboarded', false);
            if (context.mounted) toast(context, 'Guide will show on next launch');
          },
          child: const Text('Reset onboarding guide'),
        ),
        TextButton(
          onPressed: () => showDialog(context: context, builder: (c) => AlertDialog(
            title: const Text('Delete all profiles, chats and keys?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
              TextButton(onPressed: () async {
                await db.delete('p');
                await secure.deleteAll();
                await prefs.clear();
                key.clear();
                if (c.mounted) Navigator.pop(c);
                if (mounted) setState(() {});
              }, child: const Text('Delete')),
            ],
          )),
          child: const Text('Clear all data'),
        ),
      ]),
    );
  }
}
