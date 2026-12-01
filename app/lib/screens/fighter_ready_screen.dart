import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../utils/haptics.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'match_screen.dart';

/// 4b. Fighter ready — celebrates the new fighter and explains a duel in
/// 3 steps, then starts the first duel. (Fix for Petra's feedback: users
/// were confused when they landed on Home right after making the avatar.)
class FighterReadyScreen extends StatefulWidget {
  const FighterReadyScreen({super.key});

  @override
  State<FighterReadyScreen> createState() => _FighterReadyScreenState();
}

class _FighterReadyScreenState extends State<FighterReadyScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 500), Haptics.bump);
  }

  void _startFirstDuel() {
    final nav = navigatorKey.currentState!;
    nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (_) => false);
    nav.push(MaterialPageRoute(builder: (_) => const MatchScreen()));
  }

  void _judgeFirst() {
    HomeShell.tab.value = HomeShell.judgeTab;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final fighter = session.fighter;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Text('${fighter?.name ?? 'Your fighter'} is ready!', style: text.headlineMedium, textAlign: TextAlign.center)
              .animate()
              .fadeIn()
              .scale(begin: const Offset(0.7, 0.7), curve: Curves.elasticOut, duration: 900.ms),
          const SizedBox(height: 4),
          const Text('Your fighter just hit the runway.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 16)),
          const SizedBox(height: 12),
          SizedBox(
            height: 290,
            child: Stack(alignment: Alignment.bottomCenter, children: [
              Container(
                width: 230,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.lilac,
                  borderRadius: const BorderRadius.all(Radius.elliptical(230, 24)),
                  border: Border.all(color: AppColors.ink, width: 2.5),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: fighter == null
                    ? const SizedBox()
                    : AvatarView.fighter(fighter, height: 260, pose: AvatarPose.win)
                        .animate()
                        .slideY(begin: -1.5, duration: 700.ms, curve: Curves.bounceOut),
              ),
              for (final (x, y, d) in [(-110.0, 40.0, 0), (100.0, 70.0, 200), (-80.0, 170.0, 400), (120.0, 190.0, 600)])
                Positioned(
                  left: 0,
                  right: 0,
                  top: y,
                  child: Transform.translate(
                    offset: Offset(x, 0),
                    child: const Icon(Icons.auto_awesome, color: AppColors.butter, size: 30),
                  )
                      .animate(delay: (700 + d).ms, onPlay: (c) => c.repeat(reverse: true))
                      .scale(begin: const Offset(0.4, 0.4), end: const Offset(1.1, 1.1), duration: 600.ms),
                ),
            ]),
          ),
          const SizedBox(height: 20),
          InkCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('How a duel works', style: text.titleLarge),
              const SizedBox(height: 10),
              const _HowStep(n: 1, text: 'You get a stranger and a silly question, like "Who would survive a zombie apocalypse?"'),
              const _HowStep(n: 2, text: 'Other players swipe for the outfit that fits the question best.'),
              const _HowStep(n: 3, text: 'Win points and climb from Laundry Pile to Runway Menace.'),
            ]),
          ).animate(delay: 900.ms).fadeIn().slideY(begin: 0.2),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: _startFirstDuel, child: const Text('Start my first duel'))
              .animate(delay: 1200.ms, onPlay: (c) => c.repeat(reverse: true))
              .scale(begin: const Offset(1, 1), end: const Offset(1.03, 1.03), duration: 800.ms),
          TextButton(onPressed: _judgeFirst, child: const Text('Or try judging a duel first')),
        ]),
      ),
    );
  }
}

class _HowStep extends StatelessWidget {
  const _HowStep({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.butter,
            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ]),
      );
}
