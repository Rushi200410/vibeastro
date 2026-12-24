part of '../main.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Profile> list = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final l = await loadProfiles();
    if (mounted) setState(() => list = l);
  }

  Future<void> importFile() async {
    try {
      final f = await FilePicker.pickFiles();
      if (f == null) return;
      final Profile p = jsonDecode(await File(f.files.single.path!).readAsString());
      if (p['chart'] is! Map || p['chats'] is! List || p['dob'] is! String) throw 'bad';
      p['id'] = newId();
      await save(p);
      await load();
    } catch (_) {
      if (mounted) toast(context, 'That is not a VibeAstro profile file.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('VibeAstro'), actions: [
          IconButton(icon: const Icon(Icons.file_download), tooltip: 'Import profile', onPressed: importFile),
          IconButton(icon: const Icon(Icons.settings), tooltip: 'Settings',
              onPressed: () async { await go(context, const Settings()); load(); }),
        ]),
        body: list.isEmpty
            ? const Center(child: Text('Add a profile to see your chart.'))
            : ListView(children: [for (final p in list) Card(child: ListTile(
                title: Text(nameOf(p)),
                subtitle: Text(p['dob']),
                onTap: () async { await go(context, Chat(p)); load(); },
              ))]),
        bottomNavigationBar: const Banner320(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async { await go(context, const AddProfile()); load(); },
          icon: const Icon(Icons.add), label: const Text('New profile')),
      );
}

