import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/api_client.dart';
import '../data/models.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

/// 7. Duel in progress, as its own screen.
class DuelLiveScreen extends StatelessWidget {
  const DuelLiveScreen({super.key, required this.duelId});
  final int duelId;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Duel in progress')),
        body: SafeArea(
          child: DuelLiveView(
            duelId: duelId,
            onClosed: (duel) => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => ResultScreen(duel: duel)),
            ),
          ),
        ),
      );
}

/// Live duel: asks the server for new votes every few seconds and animates them.
/// Used by DuelLiveScreen and by the Duel tab.
class DuelLiveView extends StatefulWidget {
  const DuelLiveView({super.key, required this.duelId, required this.onClosed});
  final int duelId;
  final void Function(DuelInfo duel) onClosed;

  @override
  State<DuelLiveView> createState() => _DuelLiveViewState();
}

class _DuelLiveViewState extends State<DuelLiveView> {
  DuelInfo? _duel;
  Timer? _timer;
  bool _closedHandled = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(livePollInterval, (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final duel = await context.read<Session>().api.duel(widget.duelId);
      if (!mounted) return;
      setState(() => _duel = duel);
      if (!duel.isOpen && !_closedHandled) {
        _closedHandled = true;
        _timer?.cancel();
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (mounted) widget.onClosed(duel);
      }
    } on ApiException {
      // keep trying on the next tick
    }
  }

  Future<void> _demoClose() async {
    try {
      await context.read<Session>().api.closeDuelNow(widget.duelId);
      _refresh();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  String _birdLine(DuelInfo d) {
    if (d.totalVotes == 0) return 'The runway is quiet… for now.';
    if (d.myVotes > d.opponentVotes + 2) return 'Look at that strut! The crowd loves you.';
    if (d.myVotes > d.opponentVotes) return 'Ooh, you are just ahead. Hold that pose!';
    if (d.myVotes == d.opponentVotes) return "Neck and neck! This could go either way.";
    return 'OH NO. The crowd is not convinced (yet).';
  }

  @override
  Widget build(BuildContext context) {
    final d = _duel;
    if (d == null) return const Center(child: CircularProgressIndicator(color: AppColors.ink));
    final total = d.totalVotes;
    final myPct = total == 0 ? 50 : (100 * d.myVotes / total).round();

    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
      Row(children: [
        Expanded(child: Text(d.category.shortName, style: Theme.of(context).textTheme.titleMedium)),
        Pill(formatTimeLeft(d.secondsLeft), icon: Icons.timer_outlined, color: AppColors.butter),
      ]),
      const SizedBox(height: 10),
      QuestionCard(d.category),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: _FighterColumn(fighter: d.me, label: 'You', votes: d.myVotes, color: AppColors.bubblegum)),
        const SizedBox(width: 12),
        Expanded(
          child: _FighterColumn(
            fighter: d.opponent,
            label: d.opponent.name ?? 'Stranger',
            votes: d.opponentVotes,
            color: AppColors.babyBlue,
          ),
        ),
      ]),
      const SizedBox(height: 14),
      VoteSplitBar(percentLeft: myPct),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('$total / ${d.votesNeeded} votes', style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('Closes at ${d.votesNeeded} votes or when time is up',
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (total / d.votesNeeded).clamp(0.0, 1.0).toDouble()),
          duration: const Duration(milliseconds: 700),
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 10,
            color: AppColors.ink,
            backgroundColor: AppColors.white,
          ),
        ),
      ),
      const SizedBox(height: 18),
      AnnouncerBird(_birdLine(d), excited: d.totalVotes > 0),
      const SizedBox(height: 14),
      const Text("You'll see the result here as soon as the duel ends.",
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
      if (demoControls) ...[
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _demoClose, child: const Text('Demo: end duel now')),
      ],
    ]);
  }
}

class _FighterColumn extends StatelessWidget {
  const _FighterColumn({required this.fighter, required this.label, required this.votes, required this.color});
  final FighterInfo fighter;
  final String label;
  final int votes;
  final Color color;

  @override
  Widget build(BuildContext context) => InkCard(
        color: color,
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        child: Column(children: [
          AvatarView.fighter(fighter, height: 170),
          const SizedBox(height: 8),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
            child: Text('$votes votes',
                key: ValueKey(votes), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          ),
        ]),
      ).animate(key: ValueKey(votes)).shimmer(duration: 600.ms, color: AppColors.white);
}
