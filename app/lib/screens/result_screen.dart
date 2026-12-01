import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../utils/haptics.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import '../widgets/rank_progress.dart';
import 'match_screen.dart';

/// 9. Result — winner dances, loser faints, points count up.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.duel, this.celebrate = true});
  final DuelInfo duel;

  /// false when opened later from "Your duels" (no big vibration again)
  final bool celebrate;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.celebrate) Future<void>.delayed(const Duration(milliseconds: 400), Haptics.big);
    context.read<Session>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.duel;
    final user = context.watch<Session>().user;
    final text = Theme.of(context).textTheme;
    final (title, bird) = d.isDraw
        ? ("It's a draw!", 'Both fabulous. The crowd could not decide.')
        : d.iWon
            ? ('You won!', 'A STAR IS BORN. Someone fetch the pigeons.')
            : ('You lost…', 'Ouch. Brush off that runway dust and try again!');
    final myPose = d.isDraw ? AvatarPose.idle : (d.iWon ? AvatarPose.win : AvatarPose.lose);
    final theirPose = d.isDraw ? AvatarPose.idle : (d.iWon ? AvatarPose.lose : AvatarPose.win);
    final change = d.myPointsChange;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          Text(title, textAlign: TextAlign.center, style: text.headlineLarge)
              .animate()
              .scale(begin: const Offset(0.4, 0.4), curve: Curves.elasticOut, duration: 1000.ms),
          Text('${d.myVotes} – ${d.opponentVotes} votes · ${d.category.shortName}',
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 16),
          InkCard(
            color: AppColors.lilac,
            child: SizedBox(
              height: 260,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: _Podium(fighter: d.me, label: 'You', pose: myPose, crowned: d.iWon)),
                Expanded(
                  child: _Podium(
                    fighter: d.opponent,
                    label: d.opponent.name ?? 'Stranger',
                    pose: theirPose,
                    crowned: !d.iWon && !d.isDraw,
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          AnnouncerBird(bird, excited: true),
          const SizedBox(height: 16),
          InkCard(
            color: change >= 0 ? AppColors.mint : AppColors.peach,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CountUp(
                  value: change.abs(),
                  prefix: change >= 0 ? '+' : '-',
                  suffix: ' pts',
                  style: text.headlineSmall,
                ),
                const Spacer(),
                if (user != null)
                  Text('${formatPoints(user.rankPoints)} total', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              if (user != null) ...[
                const SizedBox(height: 8),
                Text(user.rankTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                RankProgress(user: user),
              ],
            ]),
          ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.2),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: () => Navigator.of(context)
                .pushReplacement(MaterialPageRoute(builder: (_) => const MatchScreen())),
            child: const Text('Duel again'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text('Home'),
          ),
        ]),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.fighter, required this.label, required this.pose, required this.crowned});
  final FighterInfo fighter;
  final String label;
  final AvatarPose pose;
  final bool crowned;

  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        SizedBox(
          height: 34,
          child: crowned
              ? const Icon(Icons.workspace_premium, size: 34, color: AppColors.ink)
                  .animate()
                  .slideY(begin: -3, duration: 700.ms, delay: 400.ms, curve: Curves.bounceOut)
                  .tint(color: AppColors.butter, end: 0.6)
              : null,
        ),
        AvatarView.fighter(fighter, height: 180, pose: pose),
        const SizedBox(height: 6),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
      ]);
}
