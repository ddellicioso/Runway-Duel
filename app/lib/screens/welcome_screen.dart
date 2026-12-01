import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/api_client.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_view.dart';
import '../widgets/common.dart';
import 'camera_screen.dart';

/// 1. Welcome — explains the game in one line and shows a mini duel.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      await context.read<Session>().ensureUser();
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CameraScreen()));
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(children: [
            const Spacer(),
            Text('Runway Duel', style: text.headlineLarge)
                .animate()
                .fadeIn(duration: 400.ms)
                .scale(begin: const Offset(0.8, 0.8), curve: Curves.elasticOut, duration: 900.ms),
            const SizedBox(height: 8),
            Text(
              'Snap your outfit. Battle strangers.\nThe crowd decides.',
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            // A mini duel so people *see* the idea right away
            InkCard(
              color: AppColors.lilac,
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const AvatarView(height: 170, headStyle: 'classic', pose: AvatarPose.win)
                      .animate()
                      .slideX(begin: -1.2, duration: 600.ms, curve: Curves.easeOutBack),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 70),
                    child: Text('VS', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                  ).animate(delay: 500.ms).scale(begin: const Offset(0, 0), curve: Curves.elasticOut, duration: 800.ms),
                  const AvatarView(height: 170, headStyle: 'cat_ears')
                      .animate()
                      .slideX(begin: 1.2, duration: 600.ms, curve: Curves.easeOutBack),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _Step(n: 1, text: 'Snap a photo of your outfit'),
            const _Step(n: 2, text: 'Become a cute cartoon fighter (your face is never shown)'),
            const _Step(n: 3, text: 'Duel strangers in silly questions, the crowd votes'),
            const Spacer(),
            ElevatedButton(
              onPressed: _busy ? null : _start,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 22, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.ink))
                  : const Text('Make my fighter'),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.butter,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.ink, width: 2),
            ),
            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
        ]),
      ).animate(delay: (200 * n).ms).fadeIn().slideY(begin: 0.3);
}
