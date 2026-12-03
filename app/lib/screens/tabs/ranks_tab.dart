import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/session.dart';
import '../../theme/app_colors.dart';
import '../../utils/haptics.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/common.dart';
import '../../widgets/rank_progress.dart';

const _lockedFill = Color(0xFFE6E1DE);
const _meRow = Color(0xFFFCD9E6); // light bubblegum

/// 10. Rankings — Duolingo-style leagues.
/// A row of trophies (one per rank) scrolls sideways with YOUR league in the
/// middle. Leagues you reached show who is in them; higher ones are locked.
class RanksTab extends StatefulWidget {
  const RanksTab({super.key});

  @override
  State<RanksTab> createState() => _RanksTabState();
}

class _RanksTabState extends State<RanksTab> {
  final _scroll = ScrollController();
  Leagues? _data;
  int _selected = 0;
  double _itemWidth = 110; // set from the screen width
  double _viewWidth = 0;
  bool _centeredOnce = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<Session>().api.leaderboard();
      if (!mounted) return;
      setState(() {
        _data = data;
        _selected = data.currentTier;
      });
      _centeredOnce = false; // the trophy row centres your league once it is drawn
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  /// Slide a trophy to the middle of the screen. The first and last trophies
  /// stay at the edge (no empty space next to them), like Duolingo.
  void _scrollTo(int index) {
    if (!_scroll.hasClients) return;
    final target = index * _itemWidth + _itemWidth / 2 - _viewWidth / 2;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
    );
  }

  void _centerAfterLayout() {
    if (_centeredOnce) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _centeredOnce || _data == null) return;
      if (_scroll.hasClients) {
        _centeredOnce = true;
        _scrollTo(_data!.currentTier);
      } else {
        _centerAfterLayout(); // list not attached yet, try next frame
      }
    });
  }

  void _select(int index) {
    Haptics.tick();
    setState(() => _selected = index);
    _scrollTo(index);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) return const Center(child: CircularProgressIndicator(color: AppColors.ink));
    final league = data.tiers[_selected];
    final text = Theme.of(context).textTheme;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text('${league.title} League', key: ValueKey(league.index), style: text.headlineSmall),
          ),
          const SizedBox(height: 2),
          Row(children: [
            Icon(league.unlocked ? Icons.emoji_events_outlined : Icons.lock_outline,
                size: 16, color: AppColors.muted),
            const SizedBox(width: 4),
            Text(
              _rangeText(league).toUpperCase(),
              style: const TextStyle(
                  color: AppColors.muted, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.8),
            ),
          ]),
        ]),
      ),
      // Trophy row, scrolls sideways
      SizedBox(
        height: 150,
        child: LayoutBuilder(builder: (context, c) {
          _viewWidth = c.maxWidth;
          _itemWidth = c.maxWidth / 3.4; // ~3 trophies + a peek of the next one
          _centerAfterLayout();
          return ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemExtent: _itemWidth,
            itemCount: data.tiers.length,
            itemBuilder: (context, i) => _TrophyItem(
              league: data.tiers[i],
              selected: i == _selected,
              onTap: () => _select(i),
            ),
          );
        }),
      ),
      Container(height: 2.5, color: AppColors.ink),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.ink,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: league.unlocked
                ? _LeagueList(key: ValueKey('list-${league.index}'), league: league, data: data)
                : _LockedLeague(key: ValueKey('lock-${league.index}'), league: league, myPoints: data.myPoints),
          ),
        ),
      ),
    ]);
  }

  String _rangeText(League l) {
    if (!l.unlocked) return 'Unlocks at ${formatPoints(l.minPoints)} pts';
    if (l.maxPoints == null) return '${formatPoints(l.minPoints)}+ pts';
    return '${formatPoints(l.minPoints)} – ${formatPoints(l.maxPoints!)} pts';
  }
}

/// One trophy in the sideways row. Bigger when selected.
class _TrophyItem extends StatelessWidget {
  const _TrophyItem({required this.league, required this.selected, required this.onTap});
  final League league;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        AnimatedScale(
          scale: selected ? 1.15 : 0.8,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          child: TrophyBadge(title: league.title, locked: !league.unlocked),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 30,
          child: league.isCurrent
              ? const Pill('YOU', color: AppColors.bubblegum)
              : Text(
                  league.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: league.unlocked ? AppColors.ink : AppColors.muted,
                  ),
                ),
        ),
      ]),
    );
  }
}

/// A little trophy cup in the league's colour (grey + lock when locked).
class TrophyBadge extends StatelessWidget {
  const TrophyBadge({super.key, required this.title, this.locked = false});
  final String title;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = leagueLooks[title] ?? (AppColors.lilac, Icons.emoji_events);
    final fill = locked ? _lockedFill : color;
    final line = locked ? AppColors.muted : AppColors.ink;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 66,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: line, width: 2.5),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12), bottom: Radius.circular(34)),
        ),
        child: Icon(locked ? Icons.lock : icon, size: 28, color: line),
      ),
      Container(
        width: 14,
        height: 9,
        decoration: BoxDecoration(
          color: fill,
          border: Border.symmetric(vertical: BorderSide(color: line, width: 2.5)),
        ),
      ),
      Container(
        width: 46,
        height: 12,
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: line, width: 2.5),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    ]);
  }
}

/// Players in a league you reached.
class _LeagueList extends StatelessWidget {
  const _LeagueList({super.key, required this.league, required this.data});
  final League league;
  final Leagues data;

  @override
  Widget build(BuildContext context) {
    final next = league.index + 1 < data.tiers.length ? data.tiers[league.index + 1] : null;
    final below = league.index > 0 ? data.tiers[league.index - 1] : null;
    final color = (leagueLooks[league.title] ?? (AppColors.lilac, Icons.emoji_events)).$1;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      children: [
        if (league.isCurrent && next != null)
          _ZoneBanner(
            icon: Icons.arrow_upward_rounded,
            text: 'Promotion: reach ${formatPoints(next.minPoints)} pts to unlock ${next.title}',
            color: AppColors.mint,
          )
        else if (league.isCurrent)
          const _ZoneBanner(icon: Icons.star_rounded, text: "You're in the top league!", color: AppColors.butter)
        else
          const _ZoneBanner(icon: Icons.check_rounded, text: 'You climbed past this league', color: AppColors.lilac),
        const SizedBox(height: 6),
        if (league.players.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Nobody here right now.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          ),
        for (final (i, p) in league.players.indexed)
          _PlayerRow(player: p, badgeColor: color).animate(delay: (35 * i).ms).fadeIn().slideX(begin: 0.06),
        if (league.isCurrent && below != null) ...[
          const SizedBox(height: 10),
          _ZoneBanner(
            icon: Icons.arrow_downward_rounded,
            text: 'Below ${formatPoints(league.minPoints)} pts you drop to ${below.title}',
            color: AppColors.peach,
          ),
        ],
      ],
    );
  }
}

class _ZoneBanner extends StatelessWidget {
  const _ZoneBanner({required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: InkCard(
          color: color,
          radius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Icon(icon, color: AppColors.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
            ),
          ]),
        ),
      );
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({required this.player, required this.badgeColor});
  final LeaguePlayer player;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    final top3 = player.position <= 3;
    return Container(
      color: player.isMe ? _meRow : null,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(children: [
        SizedBox(
          width: 34,
          child: Text(
            '${player.position}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: top3 || player.isMe ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
        AvatarBadge(headStyle: player.headStyle, size: 50, background: badgeColor),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              player.isMe ? '${player.nickname} (you)' : player.nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            if (player.isBot)
              const Text('starter fighter', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ),
        Text(
          '${formatPoints(player.points)} pts',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: player.isMe ? AppColors.ink : AppColors.muted,
          ),
        ),
      ]),
    );
  }
}

/// A league above yours: locked, but shows how far you are.
class _LockedLeague extends StatelessWidget {
  const _LockedLeague({super.key, required this.league, required this.myPoints});
  final League league;
  final int myPoints;

  @override
  Widget build(BuildContext context) {
    final needed = league.minPoints - myPoints;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 24),
      children: [
        Center(child: Transform.scale(scale: 1.4, child: TrophyBadge(title: league.title, locked: true)))
            .animate()
            .shake(hz: 3, duration: 500.ms),
        const SizedBox(height: 28),
        Text('${league.title} League is locked',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Win duels to reach ${formatPoints(league.minPoints)} pts and unlock it.\n'
          '${league.playerCount} ${league.playerCount == 1 ? 'player is' : 'players are'} already here.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 15),
        ),
        const SizedBox(height: 20),
        InkProgressBar(value: myPoints / league.minPoints, height: 16),
        const SizedBox(height: 6),
        Text('${formatPoints(needed)} pts to go',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}
