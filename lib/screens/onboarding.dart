part of '../main.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final page = PageController();
  int i = 0;
  static const slides = [
    '🔭\n\nYour chart is calculated on this phone: fast, private, offline.',
    '💬\n\nGet a first reading, then chat in English, Hindi or Hinglish.',
    '🔑\n\nAdd your own AI key once. Open link, sign in, create and copy the key, paste it here.',
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: Column(children: [
          Expanded(child: PageView(
            controller: page,
            onPageChanged: (n) => setState(() => i = n),
            children: [for (final s in slides) Center(child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(s, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24))))],
          )),
          Padding(padding: const EdgeInsets.all(24), child: FilledButton(
            onPressed: () async {
              if (i < 2) {
                page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
                return;
              }
              await prefs.setBool('onboarded', true);
              if (!context.mounted) return;
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Home()));
              go(context, const Settings());
            },
            child: Text(i < 2 ? 'Next' : 'Set up AI (you can skip)'),
          )),
        ])),
      );
}

