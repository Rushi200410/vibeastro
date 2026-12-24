part of '../main.dart';

class Chat extends StatefulWidget {
  final Profile p;
  const Chat(this.p, {super.key});
  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  bool busy = false;
  Profile get p => widget.p;
  List get chats => p['chats'];
  static const chips = [
    'What are my weaknesses & how do I work on them?',
    'Which career field suits my future best?',
    'What am I naturally most interested in?',
    'Long-term future: should I focus on this path?',
    'Short-term future: what should I do next?',
    'What does my love life look like?',
    'What does my wealth & money life look like?',
  ];

  @override
  void dispose() {
    tts.stop();
    input.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() job) async {
    setState(() => busy = true);
    try {
      await job();
      await save(p);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> reading() => run(() async {
        p['reading'] = await askAI(
            'You are a warm Gen Z astrologer. Reply in STRICTLY 3 to 4 short lines: relatable, '
            'a little mysterious, empowering. Gently name a feeling they may be carrying.\n${chartContext(p)}',
            [{'role': 'user', 'text': 'Give my first reading.'}]);
      });

  /// Rewarded ad. If no ad loads, the message goes through.
  Future<bool> adGate() async {
    final done = Completer<bool>();
    var earned = false;
    RewardedAd.load(
      adUnitId: Platform.isIOS
          ? 'ca-app-pub-3940256099942544/1712485313'
          : 'ca-app-pub-3940256099942544/5224354917',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdFailedToLoad: (_) => done.complete(true),
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (a) { a.dispose(); done.complete(earned); },
            onAdFailedToShowFullScreenContent: (a, _) { a.dispose(); done.complete(true); },
          );
          ad.show(onUserEarnedReward: (_, __) => earned = true);
        },
      ),
    );
    return done.future;
  }

  Future<void> send(String text) async {
    if (busy || text.trim().isEmpty) return;
    buzz();
    setState(() => busy = true);
    if (p['used'] >= 5 && !await adGate()) {
      if (mounted) setState(() => busy = false);
      return;
    }
    if (!mounted) return;
    await run(() async {
      var recent = chats.length > 10 ? chats.sublist(chats.length - 10) : chats;
      final msg = {'role': 'user', 'text': text.trim()};
      final reply = await askAI(
          'You are a kind astrologer for Gen Z. Reply briefly in the language and script the user '
          'types. Astrology is for reflection: no certain predictions, and no medical, legal or '
          'financial directives. Sometimes add 1-2 follow-up questions the user could ask you, each on its own line starting with » .\n${chartContext(p)}',
          [...recent.cast<Map>(), msg]);
      chats.addAll([msg, {'role': 'assistant', 'text': reply}]);
      p['used']++;
      input.clear();
    });
  }

  void export() {
    final summary = '# Astrology context\n${chartContext(p)}\nReading: ${p['reading'] ?? '-'}\n'
        '${chats.map((m) {
      final t = (m['text'] as String).replaceAll(RegExp(r'\s+'), ' ');
      return '${m['role'] == 'user' ? 'Q' : 'A'}: ${t.length > 200 ? '${t.substring(0, 200)}…' : t}';
    }).join('\n')}';
    showModalBottomSheet(context: context, builder: (c) => SafeArea(child: Wrap(children: [
      ListTile(title: const Text('Copy AI context'), onTap: () {
        Clipboard.setData(ClipboardData(text: summary));
        Navigator.pop(c);
      }),
      ListTile(title: const Text('Share .vibeastro.json file'), onTap: () async {
        Navigator.pop(c);
        final f = File('${(await getTemporaryDirectory()).path}/profile.vibeastro.json');
        await f.writeAsString(jsonEncode({...p, 'name': nameOf(p)}));
        final box = mounted ? this.context.findRenderObject() as RenderBox? : null;
        await SharePlus.instance.share(ShareParams(files: [XFile(f.path)],
            sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
      }),
    ])));
  }

  Widget bubble(String text, bool mine) => Card(
        color: mine ? const Color(0xFF3B2A6B) : null,
        child: ListTile(
          title: Text(text),
          trailing: mine ? null : Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.volume_up), tooltip: 'Read aloud', onPressed: () => speak(text)),
            IconButton(icon: const Icon(Icons.stop), tooltip: 'Stop', onPressed: tts.stop),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${nameOf(p)}  ${p['time'] ?? ''}'), actions: [
          IconButton(icon: const Icon(Icons.ios_share), tooltip: 'Export', onPressed: export),
        ]),
        body: SafeArea(child: Column(children: [
          Expanded(child: ListView(padding: const EdgeInsets.all(8), children: [
            Text((p['chart']['positions'] as Map).entries.map((e) => '${e.key}: ${e.value}').join('\n')),
            if (p['reading'] != null)
              bubble(p['reading'], false)
            else
              FilledButton(onPressed: busy ? null : reading, child: const Text('Get my first reading')),
            for (final m in chats) bubble(m['text'], m['role'] == 'user'),
          ])),
          if (busy) const LinearProgressIndicator(),
          SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final c in [
              if (chats.isNotEmpty)
                for (final l in (chats.last['text'] as String).split('\n'))
                  if (l.startsWith('»')) l.substring(1).trim(),
              ...chips
            ]) Padding(padding: const EdgeInsets.only(left: 8),
                child: ActionChip(label: Text(c), onPressed: () => send(c))),
          ])),
          Text(p['used'] < 5 ? 'Free chats left: ${5 - p['used']}/5' : 'Watch a quick ad to send'),
          Padding(padding: const EdgeInsets.all(8), child: TextField(
            controller: input,
            onSubmitted: send,
            decoration: InputDecoration(hintText: 'Ask your astrologer',
                suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: () => send(input.text))),
          )),
        ])),
      );
}

