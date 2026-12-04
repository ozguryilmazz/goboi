import 'package:flutter/material.dart';

void main() => runApp(const GoboiEbeveynApp());

/// Ebeveyn uygulaması. Giriş yapan Google hesabına göre iki rolden biriyle
/// açılır: yönetici (sorular, market, bildirim, istatistik, ayarlar) ya da
/// izleyici (özet, istatistik, alım geçmişi).
class GoboiEbeveynApp extends StatelessWidget {
  const GoboiEbeveynApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Goboi Ebeveyn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), useMaterial3: true),
      // TODO: Firebase Auth (Google) bağlanınca role göre yönlendirilecek.
      home: const AdminShell(),
    );
  }
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  static const _tabs = [
    (icon: Icons.quiz_rounded, label: 'Sorular'),
    (icon: Icons.storefront_rounded, label: 'Market'),
    (icon: Icons.campaign_rounded, label: 'Bildirim'),
    (icon: Icons.insights_rounded, label: 'İstatistik'),
    (icon: Icons.settings_rounded, label: 'Ayarlar'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_tabs[_tab].label)),
      body: Center(child: Text('${_tabs[_tab].label} yakında')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}
