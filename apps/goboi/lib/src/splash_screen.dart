import 'package:flutter/material.dart';

/// Açılış ekranı: GIF oynarken yükleme çubuğu dolar, GIF bitince ana ekrana
/// geçilir. GIF hazır olana kadar yer tutucu bir logo gösterilir.
///
/// TODO: GIF gelince `assets/splash.gif` eklenecek ve [duration] GIF'in
/// süresine eşitlenecek; ikinci açılıştan itibaren kısaltılacak.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.duration = const Duration(seconds: 3),
  });

  final WidgetBuilder next;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            Navigator.of(context).pushReplacement(MaterialPageRoute(builder: widget.next));
          }
        })
        ..forward();

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.primaryContainer,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Text('Goboi',
                style: Theme.of(context)
                    .textTheme
                    .displayMedium
                    ?.copyWith(fontWeight: FontWeight.w800, color: scheme.onPrimaryContainer)),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 48, 48),
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: _progress.value, minHeight: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
