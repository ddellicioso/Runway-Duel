import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../duel_live_screen.dart';
import '../match_screen.dart';
import '../result_screen.dart';

/// The "Duel" tab: jumps straight to your ongoing duel
/// (the shortcut button added after the user tests).
class DuelTab extends StatefulWidget {
  const DuelTab({super.key});

  @override
  State<DuelTab> createState() => _DuelTabState();
}

class _DuelTabState extends State<DuelTab> {
  List<DuelInfo>? _duels;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final duels = await context.read<Session>().api.myDuels();
      if (mounted) setState(() => _duels = duels);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _duels = []);
        showMessage(context, e.message);
      }
    }
  }

  Future<void> _newDuel() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MatchScreen()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final duels = _duels;
    if (duels == null) return const Center(child: CircularProgressIndicator(color: AppColors.ink));

    final open = duels.where((d) => d.isOpen).toList();
    if (open.isNotEmpty) {
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(children: [
            Text('Your duel', style: Theme.of(context).textTheme.headlineSmall),
            const Spacer(),
            if (open.length > 1) Pill('${open.length} live', color: AppColors.butter),
          ]),
        ),
        Expanded(
          child: DuelLiveView(
            key: ValueKey(open.first.id),
            duelId: open.first.id,
            onClosed: (duel) async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(duel: duel)));
              _load();
            },
          ),
        ),
      ]);
    }

    final last = duels.isEmpty ? null : duels.first;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_fire_department_outlined, size: 72, color: AppColors.ink),
          const SizedBox(height: 12),
          Text('No duel on the runway', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            last == null
                ? 'Start your first duel and let the crowd decide!'
                : 'Your last duel: ${last.isDraw ? 'a draw' : (last.iWon ? 'you won' : 'you lost')} '
                    'vs ${last.opponent.name ?? 'a stranger'}.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 22),
          ElevatedButton(onPressed: _newDuel, child: const Text('Find a duel')),
        ]),
      ),
    );
  }
}
