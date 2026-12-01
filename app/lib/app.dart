import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'state/session.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Lets screens navigate after they replaced themselves (e.g. onboarding -> first duel).
final navigatorKey = GlobalKey<NavigatorState>();

class RunwayDuelApp extends StatelessWidget {
  const RunwayDuelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Runway Duel',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: buildAppTheme(),
      home: const StartGate(),
    );
  }
}

/// First screen: waits for the session, then shows Welcome or Home.
class StartGate extends StatelessWidget {
  const StartGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    if (session.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.ink)),
      );
    }
    return session.hasFighter ? const HomeShell() : const WelcomeScreen();
  }
}
