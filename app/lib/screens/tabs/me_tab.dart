import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../state/session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/avatar_view.dart';
import '../../widgets/common.dart';
import '../../widgets/rank_progress.dart';
import '../camera_screen.dart';
import '../fighter_setup_screen.dart';

/// "Me" — your fighter, stats, and buttons to change head or outfit.
class MeTab extends StatelessWidget {
  const MeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final user = session.user;
    final fighter = session.fighter;
    final text = Theme.of(context).textTheme;
    if (user == null) return const Center(child: CircularProgressIndicator(color: AppColors.ink));

    return RefreshIndicator(
      onRefresh: session.refresh,
      color: AppColors.ink,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        Text(user.nickname, style: text.headlineSmall, textAlign: TextAlign.center),
        Text(user.rankTitle, style: const TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        if (fighter != null)
          Center(child: AvatarView.fighter(fighter, height: 280)).animate().fadeIn(duration: 400.ms),
        const SizedBox(height: 16),
        InkCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${formatPoints(user.rankPoints)} pts', style: text.titleLarge),
              const Spacer(),
              Pill(user.rankTitle, color: AppColors.bubblegum),
            ]),
            const SizedBox(height: 8),
            RankProgress(user: user),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _Stat(label: 'Judge points', value: '${user.judgePoints}', color: AppColors.mint)),
          const SizedBox(width: 10),
          Expanded(child: _Stat(label: 'Judge rank', value: user.judgeTitle, color: AppColors.lilac)),
        ]),
        if (session.me!.nemeses.isNotEmpty) ...[
          const SizedBox(height: 12),
          InkCard(
            color: AppColors.peach,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your nemeses', style: text.titleMedium),
              for (final n in session.me!.nemeses) Text('${n.nickname} · beat you ${n.losses}×'),
            ]),
          ),
        ],
        const SizedBox(height: 20),
        if (fighter != null)
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => FighterSetupScreen(fighter: fighter, editing: true)),
            ),
            icon: const Icon(Icons.face_retouching_natural),
            label: const Text('Change head or name'),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CameraScreen())),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('New outfit photo'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Your face is never stored: the server removes everything above your shoulders '
          'and deletes the original photo.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => InkCard(
        color: color,
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ]),
      );
}
