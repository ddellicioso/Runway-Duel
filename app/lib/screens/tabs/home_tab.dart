import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/common.dart';
import '../../widgets/rank_progress.dart';
import '../duel_live_screen.dart';
import '../home_shell.dart';
import '../match_screen.dart';
import '../result_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<DuelInfo>? _duels;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final session = context.read<Session>();
    try {
      final duels = await session.api.myDuels();
      await session.refresh();
      if (mounted) setState(() => _duels = duels);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _findDuel() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MatchScreen()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final user = session.user;
    final fighter = session.fighter;
    final text = Theme.of(context).textTheme;
    final noDuelsYet = _duels != null && _duels!.isEmpty;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.ink,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        Row(children: [
          Expanded(child: Text('Hi, ${user?.nickname ?? 'fighter'}', style: text.headlineSmall)),
          if (user != null) Pill('${formatPoints(user.rankPoints)} pts', color: AppColors.butter),
        ]),
        const SizedBox(height: 14),
        if (user != null)
          InkCard(
            child: Row(children: [
              if (fighter != null) AvatarView.fighter(fighter, height: 96, pose: AvatarPose.still),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Rank', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  Text(user.rankTitle, style: text.titleLarge),
                  const SizedBox(height: 8),
                  RankProgress(user: user),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 18),
        // "Next step" hint (fix from Petra's test: users didn't know what to do on Home)
        if (noDuelsYet) ...[
          Center(
            child: Column(children: [
              const Pill('Next step: tap here to duel a stranger', color: AppColors.mint),
              const Icon(Icons.arrow_drop_down, size: 34, color: AppColors.ink),
            ]),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: 6, duration: 600.ms),
        ],
        ElevatedButton.icon(
          onPressed: _findDuel,
          icon: const Icon(Icons.local_fire_department),
          label: const Text('Find a duel'),
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(62)),
        ),
        const SizedBox(height: 12),
        InkCard(
          color: AppColors.lilac,
          padding: EdgeInsets.zero,
          child: ListTile(
            onTap: () => HomeShell.tab.value = HomeShell.judgeTab,
            leading: const Icon(Icons.swipe, color: AppColors.ink),
            title: const Text('Judge duels', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Swipe for the outfit that fits the question'),
            trailing: const Icon(Icons.arrow_forward, color: AppColors.ink),
          ),
        ),
        if (session.me?.nemeses.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          InkCard(
            color: AppColors.peach,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              const Icon(Icons.bolt, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Nemesis: ${session.me!.nemeses.first.nickname} beat you '
                    '${session.me!.nemeses.first.losses} times.'),
              ),
              TextButton(onPressed: _findDuel, child: const Text('Revenge?')),
            ]),
          ).animate().shake(delay: 400.ms, hz: 3),
        ],
        const SizedBox(height: 22),
        Text('Your duels', style: text.titleMedium),
        const SizedBox(height: 8),
        if (_duels == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: AppColors.ink)),
          )
        else if (_duels!.isEmpty)
          const Text('No duels yet. Your first one is one tap away!', style: TextStyle(color: AppColors.muted))
        else
          for (final (i, d) in _duels!.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _DuelRow(duel: d, onClosed: _load).animate(delay: (60 * i).ms).fadeIn().slideX(begin: 0.1),
            ),
      ]),
    );
  }
}

/// Tapping a duel expands it into the full screen (OpenContainer).
class _DuelRow extends StatelessWidget {
  const _DuelRow({required this.duel, required this.onClosed});
  final DuelInfo duel;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    final (label, color) = duel.isOpen
        ? ('LIVE', AppColors.butter)
        : duel.isDraw
            ? ('DRAW', AppColors.lilac)
            : duel.iWon
                ? ('WON', AppColors.mint)
                : ('LOST', AppColors.peach);
    return OpenContainer(
      transitionType: ContainerTransitionType.fadeThrough,
      closedElevation: 0,
      openElevation: 0,
      closedColor: AppColors.white,
      openColor: AppColors.cream,
      closedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.ink, width: 2.5),
      ),
      onClosed: (_) => onClosed(),
      openBuilder: (context, _) =>
          duel.isOpen ? DuelLiveScreen(duelId: duel.id) : ResultScreen(duel: duel, celebrate: false),
      closedBuilder: (context, open) => ListTile(
        onTap: open,
        leading: AvatarBadge(headStyle: duel.opponent.headStyle, background: AppColors.babyBlue),
        title: Text('vs ${duel.opponent.name ?? 'a stranger'}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${duel.category.shortName} · ${duel.myVotes}–${duel.opponentVotes}'),
        trailing: Pill(label, color: color),
      ),
    );
  }
}
