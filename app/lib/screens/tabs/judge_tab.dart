import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:provider/provider.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/session.dart';
import '../../theme/app_colors.dart';
import '../../utils/haptics.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/common.dart';
import '../voted_screen.dart';

/// 8. Judge — Tinder-style swipe voting (Petra's suggestion).
/// Swipe LEFT = outfit A wins, swipe RIGHT = outfit B wins.
/// While dragging, a WINNER stamp fades in on the side you move towards.
class JudgeTab extends StatefulWidget {
  const JudgeTab({super.key});

  @override
  State<JudgeTab> createState() => _JudgeTabState();
}

class _JudgeTabState extends State<JudgeTab> {
  final _controller = CardSwiperController();
  final _watch = Stopwatch();
  List<JudgeCard>? _cards;
  int _batch = 0; // new key for every batch so the swiper starts fresh
  int _current = 0;
  bool _showHint = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _cards = null);
    try {
      final cards = await context.read<Session>().api.duelsToJudge();
      if (!mounted) return;
      setState(() {
        _cards = cards;
        _batch++;
        _current = 0;
      });
      _watch
        ..reset()
        ..start();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _cards = []);
        showMessage(context, e.message);
      }
    }
  }

  bool _onSwipe(int previousIndex, int? currentIndex, CardSwiperDirection direction) {
    final card = _cards![previousIndex];
    final pick = direction == CardSwiperDirection.left ? 'a' : 'b';
    final seconds = _watch.elapsedMilliseconds / 1000;
    _watch
      ..reset()
      ..start();
    Haptics.vote();
    setState(() {
      _current = currentIndex ?? previousIndex + 1;
      _showHint = false;
    });
    unawaited(_sendVote(card, pick, seconds));
    return true; // let the card fly away right away
  }

  Future<void> _sendVote(JudgeCard card, String pick, double seconds) async {
    final session = context.read<Session>();
    try {
      final result = await session.api.vote(card.id, pick, secondsToVote: seconds);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VotedScreen(card: card, result: result)),
      );
      _watch
        ..reset()
        ..start();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _report() async {
    final cards = _cards;
    if (cards == null || _current >= cards.length) return;
    final card = cards[_current];
    final which = await showModalBottomSheet<FighterInfo>(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Which photo is not okay?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
          ListTile(title: const Text('Outfit A (left)'), onTap: () => Navigator.pop(context, card.a)),
          ListTile(title: const Text('Outfit B (right)'), onTap: () => Navigator.pop(context, card.b)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (which == null || !mounted) return;
    try {
      final msg = await context.read<Session>().api.report(which.id);
      if (mounted) showMessage(context, msg);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(children: [
        Row(children: [
          Text('Who wins?', style: text.headlineSmall),
          const Spacer(),
          if (cards != null && cards.isNotEmpty)
            Text('Duel ${(_current + 1).clamp(1, cards.length)} of ${cards.length}',
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Expanded(child: _body(cards)),
      ]),
    );
  }

  Widget _body(List<JudgeCard>? cards) {
    if (cards == null) return const Center(child: CircularProgressIndicator(color: AppColors.ink));
    if (cards.isEmpty || _current >= cards.length) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.celebration_outlined, size: 64, color: AppColors.ink),
          const SizedBox(height: 12),
          const Text('No duels to judge right now.', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Come back in a bit, new outfits arrive all the time.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Check again')),
        ]),
      );
    }

    return Column(children: [
      Expanded(
        child: CardSwiper(
          key: ValueKey(_batch),
          controller: _controller,
          cardsCount: cards.length,
          numberOfCardsDisplayed: cards.length >= 2 ? 2 : 1,
          isLoop: false,
          threshold: 40,
          maxAngle: 25,
          backCardOffset: const Offset(0, 14),
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 20),
          allowedSwipeDirection: AllowedSwipeDirection.symmetric(horizontal: true),
          onSwipe: _onSwipe,
          onEnd: () => setState(() => _current = cards.length),
          cardBuilder: (context, index, horizontalPercent, verticalPercent) =>
              _DuelCard(card: cards[index], dragPercent: horizontalPercent),
        ),
      ),
      const SizedBox(height: 6),
      // Labels left/right, small hint in the middle that gently wiggles
      // (Expanded keeps it between the labels so it never covers them)
      Row(children: [
        const Text('← A wins', style: TextStyle(fontWeight: FontWeight.w800)),
        Expanded(
          child: Center(
            child: _showHint
                ? const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Pill('Swipe to vote', icon: Icons.swipe),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).moveX(
                      begin: -5, end: 5, duration: 900.ms, curve: Curves.easeInOut)
                : const SizedBox.shrink(),
          ),
        ),
        const Text('B wins →', style: TextStyle(fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 8),
      // Tap buttons as a backup for people who don't swipe
      Row(children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => _controller.swipe(CardSwiperDirection.left),
            child: const Text('A wins'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _controller.swipe(CardSwiperDirection.right),
            child: const Text('B wins'),
          ),
        ),
      ]),
      TextButton(
        onPressed: _report,
        child: const Text('Report a photo', style: TextStyle(color: AppColors.muted, fontSize: 13)),
      ),
    ]);
  }
}

/// One duel as a swipe card: question on top, outfit A | outfit B.
class _DuelCard extends StatelessWidget {
  const _DuelCard({required this.card, required this.dragPercent});
  final JudgeCard card;

  /// -100..100 while dragging (negative = towards A / left)
  final int dragPercent;

  @override
  Widget build(BuildContext context) {
    final towardsA = (-dragPercent / 100).clamp(0.0, 1.0).toDouble();
    final towardsB = (dragPercent / 100).clamp(0.0, 1.0).toDouble();
    // InkClip keeps the rounded corners clean (no colour painted over the border)
    return InkClip(
      radius: 24,
      borderWidth: 3,
      child: Column(children: [
        Container(
          width: double.infinity,
          color: AppColors.butter,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Column(children: [
            Text(card.category.question,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(card.category.hint,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
          ]),
        ),
        Container(height: 3, color: AppColors.ink),
        Expanded(
          child: Row(children: [
            Expanded(child: _Half(fighter: card.a, label: 'A', color: AppColors.bubblegum, stamp: towardsA)),
            Container(width: 3, color: AppColors.ink),
            Expanded(child: _Half(fighter: card.b, label: 'B', color: AppColors.babyBlue, stamp: towardsB)),
          ]),
        ),
      ]),
    );
  }
}

class _Half extends StatelessWidget {
  const _Half({required this.fighter, required this.label, required this.color, required this.stamp});
  final FighterInfo fighter;
  final String label;
  final Color color;
  final double stamp; // 0..1 how much the WINNER stamp shows

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Color.lerp(AppColors.white, color, 0.35 + stamp * 0.65),
      child: Stack(children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 16, 6, 36),
            child: LayoutBuilder(
              builder: (context, c) => Center(
                child: AvatarView.fighter(
                  fighter,
                  height: math.min(c.maxHeight, c.maxWidth / 0.6),
                  pose: AvatarPose.still,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 8,
          left: 0,
          right: 0,
          child: Center(child: Pill('Outfit $label', color: AppColors.white)),
        ),
        if (stamp > 0)
          Positioned(
            top: 14,
            left: 0,
            right: 0,
            child: Center(
              child: Opacity(
                opacity: stamp,
                child: Transform.rotate(
                  angle: -0.25,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.butter,
                      border: Border.all(color: AppColors.ink, width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('WINNER', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
