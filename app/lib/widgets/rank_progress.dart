import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// Same thresholds as the server (backend/app/services/ranks.py).
const rankLadder = <(int, String)>[
  (0, 'Laundry Pile'),
  (1100, 'Thrift Bin'),
  (1500, 'Mannequin'),
  (1800, 'Fashion Goblin'),
  (2200, 'Runway Menace'),
];

/// Colour + icon of each league trophy.
const leagueLooks = <String, (Color, IconData)>{
  'Laundry Pile': (AppColors.babyBlue, Icons.local_laundry_service),
  'Thrift Bin': (AppColors.mint, Icons.shopping_bag),
  'Mannequin': (AppColors.lilac, Icons.accessibility_new),
  'Fashion Goblin': (AppColors.bubblegum, Icons.auto_awesome),
  'Runway Menace': (AppColors.butter, Icons.workspace_premium),
};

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
      InkProgressBar(value: rankProgress(user.rankPoints)),
      const SizedBox(height: 4),
      Text(
        next == null ? 'Top rank reached!' : '${user.pointsToNextRank} pts to $next',
        style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
      ),
    ]);
  }
}
