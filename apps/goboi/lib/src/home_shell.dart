import 'package:flutter/material.dart';

/// Ana ekran: alt menüde Kategoriler, Market, Profil, Ayarlar.
/// Üstte toplam elmas ve günlük seri sabit durur.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _tabs = [
    (icon: Icons.category_rounded, label: 'Kategoriler'),
    (icon: Icons.storefront_rounded, label: 'Market'),
    (icon: Icons.face_rounded, label: 'Profil'),
    (icon: Icons.settings_rounded, label: 'Ayarlar'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[_tab].label),
        actions: const [
          // TODO: Firestore'daki cüzdandan gelecek.
          _Counter(icon: Icons.local_fire_department_rounded, value: 0, tooltip: 'Günlük seri'),
          _Counter(icon: Icons.diamond_rounded, value: 0, tooltip: 'Toplam elmas'),
          SizedBox(width: 8),
        ],
      ),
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

class _Counter extends StatelessWidget {
  const _Counter({required this.icon, required this.value, required this.tooltip});

  final IconData icon;
  final int value;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          Icon(icon, size: 22),
          const SizedBox(width: 4),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}
