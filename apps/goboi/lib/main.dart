import 'package:flutter/material.dart';

import 'src/home_shell.dart';
import 'src/splash_screen.dart';

void main() => runApp(const GoboiApp());

class GoboiApp extends StatelessWidget {
  const GoboiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Goboi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF5B5BD6), // geçici; renkler sonra belirlenecek
        useMaterial3: true,
        // 9 yaş için büyük yazı.
        textTheme: Typography.material2021().black.apply(fontSizeFactor: 1.15),
      ),
      home: SplashScreen(next: (context) => const HomeShell()),
    );
  }
}
