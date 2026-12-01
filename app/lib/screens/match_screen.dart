import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/api_client.dart';
import '../data/models.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../utils/haptics.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import 'duel_live_screen.dart';

/// 6. Opponent found — the server matches you with someone of a similar rank
/// and rolls a random question.
class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key});

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  DuelInfo? _duel;
  String? _error;

  @override
  void initState() {
    super.initState();
    _find();
  }

  Future<void> _find() async {
    setState(() {
      _duel = null;
      _error = null;
    });
    final session = context.read<Session>();
    try {
      // A short wait makes the "searching" moment feel real
      final minimumWait = Future<void>.delayed(const Duration(milliseconds: 1200));
      final duel = await session.api.findDuel();
      await minimumWait;
      await Haptics.bump();
      await session.markFirstDuelDone();
      if (mounted) setState(() => _duel = duel);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _sendToRunway() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DuelLiveScreen(duelId: _duel!.id)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: _error != null
              ? _errorView()
              : _duel == null
                  ? _searching()
                  : _found(_duel!),
        ),
      ),
    );
  }

  Widget _searching() => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.travel_explore, size: 80, color: AppColors.ink)
            .animate(onPlay: (c) => c.repeat())
            .rotate(begin: -0.05, end: 0.05, duration: 400.ms)
            .then()
            .rotate(begin: 0.05, end: -0.05, duration: 400.ms),
        const SizedBox(height: 20),
        Text('Looking for a stranger…', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text('Someone with a similar rank', style: TextStyle(color: AppColors.muted)),
      ]);

  Widget _errorView() => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.hourglass_empty, size: 64, color: AppColors.ink),
        const SizedBox(height: 16),
        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: _find, child: const Text('Try again')),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back')),
      ]);

  Widget _found(DuelInfo duel) {
    final text = Theme.of(context).textTheme;
    return Column(children: [
      Text('Opponent found!', style: text.headlineMedium)
          .animate()
          .scale(begin: const Offset(0.6, 0.6), curve: Curves.elasticOut, duration: 800.ms),
      const SizedBox(height: 20),
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: _Side(fighter: duel.me, label: 'You', color: AppColors.bubblegum)
                .animate()
                .slideX(begin: -1.5, duration: 600.ms, curve: Curves.easeOutBack),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 120),
            child: Text('VS', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
          )
              .animate(delay: 500.ms)
              .scale(begin: const Offset(0, 0), curve: Curves.elasticOut, duration: 700.ms)
              .then()
              .shake(hz: 5, duration: 400.ms),
          Expanded(
            child: _Side(fighter: duel.opponent, label: duel.opponent.name ?? 'Stranger', color: AppColors.babyBlue)
                .animate()
                .slideX(begin: 1.5, duration: 600.ms, curve: Curves.easeOutBack),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      QuestionCard(duel.category, label: 'THE CROWD WILL ANSWER')
          .animate(delay: 800.ms)
          .fadeIn()
          .slideY(begin: 0.3),
      const SizedBox(height: 8),
      const Text('Voters judge the outfit, not the person.',
          style: TextStyle(color: AppColors.muted, fontSize: 13)),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _sendToRunway, child: const Text('Send to the runway'))
          .animate(delay: 1100.ms)
          .fadeIn(),
    ]);
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.fighter, required this.label, required this.color});
  final FighterInfo fighter;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        LayoutBuilder(
          builder: (context, c) => AvatarView.fighter(fighter, height: (c.maxWidth / 0.6).clamp(120, 230).toDouble()),
        ),
        const SizedBox(height: 8),
        Pill(label, color: color),
        if (fighter.rankPoints != null) ...[
          const SizedBox(height: 4),
          Text('${formatPoints(fighter.rankPoints!)} pts',
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ]);
}
