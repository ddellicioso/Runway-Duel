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
import '../widgets/head_painters.dart';
import 'camera_screen.dart';
import 'fighter_ready_screen.dart';
import 'home_shell.dart';

/// 4. Meet your fighter — pick a head and a name.
/// Also used from the "Me" tab to change your head later (editing: true).
class FighterSetupScreen extends StatefulWidget {
  const FighterSetupScreen({super.key, required this.fighter, this.editing = false});
  final FighterInfo fighter;
  final bool editing;

  @override
  State<FighterSetupScreen> createState() => _FighterSetupScreenState();
}

class _FighterSetupScreenState extends State<FighterSetupScreen> {
  late String _head = widget.fighter.headStyle;
  late final _name = TextEditingController(
    text: widget.fighter.name == null || widget.fighter.name == 'New fighter' ? '' : widget.fighter.name,
  );
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Give your fighter a name first!');
      return;
    }
    setState(() => _saving = true);
    final session = context.read<Session>();
    try {
      final updated = await session.api.updateFighter(widget.fighter.id, name: name, headStyle: _head);
      session.setFighter(updated);
      await session.refresh();
      if (!mounted) return;
      if (widget.editing) {
        Navigator.of(context).pop();
      } else if (!session.firstDuelDone) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const FighterReadyScreen()),
          (_) => false,
        );
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (_) => false,
        );
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: widget.editing ? AppBar(title: const Text('Edit your fighter')) : null,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          if (!widget.editing) Text('Meet your fighter', style: text.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: Stack(alignment: Alignment.bottomCenter, children: [
              Container(
                width: 240,
                height: 26,
                margin: const EdgeInsets.only(bottom: 2),
                decoration: BoxDecoration(
                  color: AppColors.lilac,
                  borderRadius: const BorderRadius.all(Radius.elliptical(240, 26)),
                  border: Border.all(color: AppColors.ink, width: 2.5),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
                    child: child,
                  ),
                  child: AvatarView(
                    key: ValueKey(_head),
                    height: 300,
                    bodyUrl: widget.fighter.bodyUrl,
                    neckX: widget.fighter.neckX,
                    headStyle: _head,
                  ),
                ),
              ),
            ]),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1),
          const SizedBox(height: 6),
          const Text('Your real outfit + cartoon filter + drawn head',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 24),
          Text('Pick a head', style: text.titleMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final style in headStyles)
              ChoiceChip(
                label: Text(headStyleLabels[style] ?? style),
                selected: _head == style,
                showCheckmark: false,
                avatar: AvatarBadge(headStyle: style, size: 26),
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                selectedColor: AppColors.bubblegum,
                backgroundColor: AppColors.white,
                side: const BorderSide(color: AppColors.ink, width: 2),
                shape: const StadiumBorder(),
                onSelected: (_) {
                  Haptics.tick();
                  setState(() => _head = style);
                },
              ),
          ]),
          const SizedBox(height: 20),
          Text('Fighter name', style: text.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'e.g. Drip Goblin', counterText: ''),
          ),
          const SizedBox(height: 24),
          Row(children: [
            if (!widget.editing) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context)
                          .pushReplacement(MaterialPageRoute(builder: (_) => const CameraScreen())),
                  child: const Text('Retake'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(widget.editing ? 'Save' : 'Use this fighter'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
