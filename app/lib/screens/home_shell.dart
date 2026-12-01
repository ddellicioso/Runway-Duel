import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../utils/haptics.dart';
import 'tabs/duel_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/judge_tab.dart';
import 'tabs/me_tab.dart';
import 'tabs/ranks_tab.dart';

/// Main app with the 5-tab bar: Home, Judge, Duel, Ranks, Me.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static const homeTab = 0, judgeTab = 1, duelTab = 2, ranksTab = 3, meTab = 4;

  /// Any screen can switch tabs: `HomeShell.tab.value = HomeShell.duelTab;`
  static final tab = ValueNotifier<int>(homeTab);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  Widget _page(int i) => switch (i) {
        HomeShell.judgeTab => const JudgeTab(key: ValueKey('judge')),
        HomeShell.duelTab => const DuelTab(key: ValueKey('duel')),
        HomeShell.ranksTab => const RanksTab(key: ValueKey('ranks')),
        HomeShell.meTab => const MeTab(key: ValueKey('me')),
        _ => const HomeTab(key: ValueKey('home')),
      };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: HomeShell.tab,
      builder: (context, index, _) => Scaffold(
        body: SafeArea(
          bottom: false,
          // Fade-through between tabs (official animations package)
          child: PageTransitionSwitcher(
            transitionBuilder: (child, primary, secondary) =>
                FadeThroughTransition(animation: primary, secondaryAnimation: secondary, child: child),
            child: _page(index),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) {
            Haptics.tick();
            HomeShell.tab.value = i;
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(
                icon: Icon(Icons.swipe_outlined), selectedIcon: Icon(Icons.swipe), label: 'Judge'),
            NavigationDestination(
                icon: Icon(Icons.local_fire_department_outlined),
                selectedIcon: Icon(Icons.local_fire_department),
                label: 'Duel'),
            NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Ranks'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Me'),
          ],
        ),
      ),
    );
  }
}
