import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/screens/practice_screen.dart';
import 'package:daily_vocab/screens/settings_screen.dart';
import 'package:daily_vocab/widgets/floating_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

class HomeShell extends StatefulWidget {
  final AppServices services;

  const HomeShell({super.key, required this.services});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  Key _todayKey = UniqueKey();

  static const _items = [
    FloatingNavItem(
      icon: Icons.wb_sunny_outlined,
      selectedIcon: Icons.wb_sunny,
      label: 'Today',
    ),
    FloatingNavItem(
      icon: Icons.style_outlined,
      selectedIcon: Icons.style,
      label: 'Practice',
    ),
    FloatingNavItem(
      icon: Icons.auto_stories_outlined,
      selectedIcon: Icons.auto_stories,
      label: 'Library',
    ),
    FloatingNavItem(
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
      label: 'Progress',
    ),
  ];

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      // Coming back to Today: rebuild it so it reloads stats and reviews.
      if (i == 0) _todayKey = UniqueKey();
      _index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final services = widget.services;

    final pages = [
      TodayScreen(key: _todayKey, services: services),
      PracticeScreen(services: services),
      const _ComingSoon(
        title: 'Library',
        icon: Icons.auto_stories_outlined,
        actions: [],
      ),
      _ComingSoon(
        title: 'Progress',
        icon: Icons.insights_outlined,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SettingsScreen(services: services),
              ),
            ),
          ),
        ],
      ),
    ];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: FloatingNavBar(
          items: _items,
          currentIndex: _index,
          onTap: _select,
        ),
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget>? actions;

  const _ComingSoon({
    required this.title,
    required this.icon,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: kNavBarClearance),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: s.primary),
              const SizedBox(height: 12),
              Text(
                'Coming soon',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
