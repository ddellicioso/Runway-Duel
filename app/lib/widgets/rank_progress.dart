import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';

/// Same thresholds as the server (backend/app/services/ranks.py).
const rankLadder = <(int, String)>[
  (0, 'Laundry Pile'),
  (1100, 'Thrift Bin'),
  (1500, 'Mannequin'),
  (1800, 'Fashion Goblin'),
  (2200, 'Runway Menace'),
];

double rankProgress(int points) {
  for (var i = 0; i < rankLadder.length - 1; i++) {
    final (lo, _) = rankLadder[i];
    final (hi, _) = rankLadder[i + 1];
    if (points < hi) return ((points - lo) / (hi - lo)).clamp(0.0, 1.0).toDouble();
  }
  return 1;
}

/// Animated bar towards the next rank.
class RankProgress extends StatelessWidget {
  const RankProgress({super.key, required this.user});
  final UserInfo user;

  @override
  Widget build(BuildContext context) {
    final next = user.nextRank;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.ink, width: 2),
            borderRadius: BorderRadius.circular(999),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: rankProgress(user.rankPoints)),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              color: AppColors.bubblegum,
              backgroundColor: AppColors.white,
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        next == null ? 'Top rank reached!' : '${user.pointsToNextRank} pts to $next',
        style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
      ),
    ]);
  }
}
