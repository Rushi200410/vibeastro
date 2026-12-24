import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class CosmicLoader extends StatefulWidget {
  const CosmicLoader({super.key});
  @override
  State<CosmicLoader> createState() => _LoaderState();
}

class _LoaderState extends State<CosmicLoader> with SingleTickerProviderStateMixin {
  static const texts = ['Mapping planetary degrees...', 'Aligning your lunar house...', 'Decoding your vibe...'];
  late final spin = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  late final Timer timer;
  int i = 0;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 900), (_) => setState(() => i++));
  }

  @override
  void dispose() {
    timer.cancel();
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Center(child: AnimatedBuilder(
              animation: spin,
              builder: (_, __) => CustomPaint(size: const Size(280, 280), painter: _Sky(spin.value)))),
          const SizedBox(height: 24),
          Text(texts[i % texts.length]),
        ]),
      );
}

class _Sky extends CustomPainter {
  final double t;
  _Sky(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final random = Random(7);
    for (var n = 0; n < 60; n++) {
      final a = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * 2 * pi * 6 + n));
      canvas.drawCircle(Offset(random.nextDouble() * size.width, random.nextDouble() * size.height),
          1.5, Paint()..color = Colors.white.withValues(alpha: a));
    }
    final ring = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFF9B6DFF);
    canvas.drawCircle(c, 130, ring);
    canvas.drawCircle(c, 95, ring);
    const glyphs = '♈♉♊♋♌♍♎♏♐♑♒♓';
    for (var n = 0; n < 12; n++) {
      final a = n * pi / 6 + t * 2 * pi;
      final g = TextPainter(
          text: TextSpan(text: '${glyphs[n]}\uFE0E',
              style: const TextStyle(fontSize: 20, color: Color(0xFFFBBF24))),
          textDirection: TextDirection.ltr)..layout();
      g.paint(canvas, c + Offset(cos(a), sin(a)) * 112 - Offset(g.width / 2, g.height / 2));
    }
    final pulse = 34 + 8 * sin(t * 2 * pi * 4);
    canvas.drawCircle(c, pulse, Paint()
      ..color = const Color(0xFF6EE7F9)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
  }

  @override
  bool shouldRepaint(_Sky old) => old.t != t;
}

class Banner320 extends StatefulWidget {
  const Banner320({super.key});
  @override
  State<Banner320> createState() => _BannerState();
}

class _BannerState extends State<Banner320> {
  late final BannerAd ad;
  bool ready = false;
  @override
  void initState() {
    super.initState();
    ad = BannerAd(
      size: AdSize.banner,
      adUnitId: Platform.isIOS
          ? 'ca-app-pub-3940256099942544/2934735716'
          : 'ca-app-pub-3940256099942544/6300978111',
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) { if (mounted) setState(() => ready = true); },
        onAdFailedToLoad: (a, _) => a.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    ad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ready
      ? SafeArea(child: SizedBox(height: 50, child: AdWidget(ad: ad)))
      : const SizedBox.shrink();
}
