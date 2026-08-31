import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'dashboard_screen.dart';
import 'jadwal_screen.dart';
import 'saya_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/floating_bottom_nav_bar.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _navHidden = false;
  final _homeKey = GlobalKey<HomeScreenState>();
  late final List<Widget> _pages;

  void _setNavHidden(bool hidden) => setState(() => _navHidden = hidden);

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeScreen(
        key: _homeKey,
        onOpenJadwal: () => _onTabChanged(2),
        onOpenDashboard: () => _onTabChanged(1),
        onAllEventsOpen: () => _setNavHidden(true),
        onAllEventsClosed: () => _setNavHidden(false),
      ),
      const DashboardScreen(),
      const JadwalScreen(),
      const SayaScreen(),
    ];
  }

  void _onTabChanged(int i) {
    setState(() => _index = i);
    if (i == 0) {
      _homeKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: IndexedStack(index: _index, children: _pages),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Visibility(
              visible: !_navHidden,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: FloatingBottomNavBar(
                currentIndex: _index,
                onTap: _onTabChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}