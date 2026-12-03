import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import 'home_shell.dart';

/// 8b. After voting — Instagram-poll-style reveal: the split bar grows and
/// "You agree with X%" counts up. Names stay hidden until the duel ends.
class VotedScreen extends StatelessWidget {
  const VotedScreen({super.key, required this.card, required this.result});
  final JudgeCard card;
  final VoteResult result;

  String get _birdLine {
    if (result.totalVotes <= 1) return 'First vote! You set the trend.';
    if (result.agreePercent >= 70) return 'Great minds dress alike.';
    if (result.agreePercent >= 50) return 'The crowd mostly agrees with you!';
    return 'Bold choice. A true fashion rebel.';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final me = result.me;
    final pickedA = result.myPick == 'a';

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          Row(children: [
            Text('Vote counted!', style: text.headlineSmall)
                .animate()
                .scale(begin: const Offset(0.6, 0.6), curve: Curves.elasticOut, duration: 800.ms),
            const Spacer(),
            Pill('Streak: ${me.judgeStreak}', icon: Icons.local_fire_department, color: AppColors.peach),
          ]),
          const SizedBox(height: 4),
          Text(card.category.question, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Pick(fighter: card.a, label: 'Outfit A', picked: pickedA, color: AppColors.bubblegum)),
            const SizedBox(width: 12),
            Expanded(child: _Pick(fighter: card.b, label: 'Outfit B', picked: !pickedA, color: AppColors.babyBlue)),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            CountUp(value: result.percentA, prefix: 'A · ', suffix: '%', style: text.titleMedium),
            const Spacer(),
            CountUp(value: result.percentB, prefix: 'B · ', suffix: '%', style: text.titleMedium),
          ]),
          const SizedBox(height: 6),
          VoteSplitBar(percentLeft: result.percentA),
          const SizedBox(height: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: result.agreePercent),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text.rich(
              TextSpan(style: const TextStyle(color: AppColors.muted, fontSize: 15), children: [
                const TextSpan(text: 'You agree with '),
                TextSpan(text: '$v%', style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900)),
                TextSpan(text: ' of judges so far · ${result.totalVotes} of ${result.votesNeeded} votes'),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          AnnouncerBird(_birdLine, excited: true),
          const SizedBox(height: 16),
          InkCard(
            color: AppColors.mint,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const CountUp(
                  value: 5,
                  prefix: '+',
                  suffix: ' judge points',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                Text(me.judgeTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              const Text('Picked the winner? +10 bonus when the duel ends. Names are revealed then too.',
                  style: TextStyle(fontSize: 13)),
            ]),
          ).animate(delay: 500.ms).fadeIn().slideY(begin: 0.2),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  HomeShell.tab.value = HomeShell.duelTab;
                  Navigator.of(context).pop();
                },
                child: const Text('My duel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Next duel →')),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.fighter, required this.label, required this.picked, required this.color});
  final FighterInfo fighter;
  final String label;
  final bool picked;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget card = InkCard(
      color: picked ? color : AppColors.white,
      borderWidth: picked ? 4 : 2.5,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      child: Column(children: [
        SizedBox(
          height: 32,
          child: picked ? const Center(child: Pill('YOUR PICK', color: AppColors.butter)) : null,
        ),
        const SizedBox(height: 6),
        AvatarView.fighter(fighter, height: 140, pose: picked ? AvatarPose.win : AvatarPose.still),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ]),
    );
    card = picked
        ? card.animate().scale(begin: const Offset(0.9, 0.9), curve: Curves.elasticOut, duration: 700.ms)
        : card.animate().fade(begin: 1, end: 0.6, duration: 400.ms);
    return card;
  }
}
