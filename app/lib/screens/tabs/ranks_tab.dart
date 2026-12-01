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

/// 10. Rankings — overall by points, or per question by wins.
class RanksTab extends StatefulWidget {
  const RanksTab({super.key});

  @override
  State<RanksTab> createState() => _RanksTabState();
}

class _RanksTabState extends State<RanksTab> {
  List<CategoryInfo> _categories = [];
  int? _categoryId; // null = overall
  Leaderboard? _board;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _load();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await context.read<Session>().api.categories();
      if (mounted) setState(() => _categories = cats);
    } on ApiException {
      // chips are optional
    }
  }

  Future<void> _load() async {
    setState(() => _board = null);
    try {
      final board = await context.read<Session>().api.leaderboard(categoryId: _categoryId);
      if (mounted) setState(() => _board = board);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  void _pick(int? id) {
    Haptics.tick();
    setState(() => _categoryId = id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user;
    final board = _board;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Text('Rankings', style: Theme.of(context).textTheme.headlineSmall),
      ),
      SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _chip('Overall', null),
            for (final c in _categories) _chip(c.shortName, c.id),
          ],
        ),
      ),
      if (user != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final (i, (_, title)) in rankLadder.indexed) ...[
              Pill(title, color: title == user.rankTitle ? AppColors.bubblegum : AppColors.white),
              if (i < rankLadder.length - 1) const Icon(Icons.arrow_forward, size: 14, color: AppColors.muted),
            ],
          ]),
        ),
      Expanded(
        child: board == null
            ? const Center(child: CircularProgressIndicator(color: AppColors.ink))
            : RefreshIndicator(
                onRefresh: _load,
                color: AppColors.ink,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: ListView(
                    key: ValueKey(_categoryId),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      if (board.top.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No winners in this category yet. Be the first!',
                              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                        ),
                      for (final (i, row) in board.top.indexed)
                        _Row(row: row, label: board.scoreLabel, isMe: row.userId == user?.id)
                            .animate(delay: (40 * i).ms)
                            .fadeIn()
                            .slideY(begin: 0.2),
                      if (board.me != null && !board.top.any((r) => r.userId == board.me!.userId)) ...[
                        const Center(child: Text('…', style: TextStyle(fontSize: 20))),
                        _Row(row: board.me!, label: board.scoreLabel, isMe: true),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    ]);
  }

  Widget _chip(String label, int? id) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _categoryId == id,
          showCheckmark: false,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
          selectedColor: AppColors.bubblegum,
          backgroundColor: AppColors.white,
          side: const BorderSide(color: AppColors.ink, width: 2),
          shape: const StadiumBorder(),
          onSelected: (_) => _pick(id),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.label, required this.isMe});
  final LeaderboardRow row;
  final String label;
  final bool isMe;

  static const _headStyles = ['classic', 'cat_ears', 'frog_hat', 'sleepy', 'dramatic'];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkCard(
          color: isMe ? AppColors.butter : AppColors.white,
          borderWidth: isMe ? 3.5 : 2.5,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            SizedBox(
              width: 30,
              child: Text('${row.position}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            ),
            AvatarBadge(headStyle: _headStyles[row.userId % _headStyles.length], size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isMe ? 'You · ${row.nickname}' : row.nickname,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(row.isBot ? '${row.rankTitle} · starter fighter' : row.rankTitle,
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
            Text('${formatPoints(row.score)} $label', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}
