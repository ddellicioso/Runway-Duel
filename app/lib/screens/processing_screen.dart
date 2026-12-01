import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../data/api_client.dart';
import '../data/models.dart';
import '../state/session.dart';
import '../theme/app_colors.dart';
import '../utils/haptics.dart';
import '../widgets/common.dart';
import 'camera_screen.dart';
import 'fighter_setup_screen.dart';

/// 3. Processing — uploads the photo and waits while the server builds the avatar.
class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key, required this.photoPath});
  final String photoPath;

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  static const _steps = ['Cutting you out', 'Hiding your face', 'Applying the cartoon filter', 'Adding your cute head'];

  int _step = 0;
  String? _error;
  Timer? _stepTimer;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _stepTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (_step < _steps.length - 1) setState(() => _step++);
    });
    _upload();
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _upload() async {
    final api = context.read<Session>().api;
    try {
      final fighter = await api.uploadPhoto(widget.photoPath);
      _pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) => _poll(fighter.id));
    } on ApiException catch (e) {
      _fail(e.message);
    }
  }

  Future<void> _poll(int id) async {
    try {
      final f = await context.read<Session>().api.fighter(id);
      if (f.isReady) {
        _pollTimer?.cancel();
        _done(f);
      } else if (f.isFailed) {
        _pollTimer?.cancel();
        _fail(f.error ?? 'Something went wrong, try another photo.');
      }
    } on ApiException {
      // temporary network problem: keep polling
    }
  }

  Future<void> _done(FighterInfo fighter) async {
    _stepTimer?.cancel();
    setState(() => _step = _steps.length);
    await Haptics.bump();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => FighterSetupScreen(fighter: fighter)),
    );
  }

  void _fail(String message) {
    _stepTimer?.cancel();
    if (mounted) setState(() => _error = message);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _error != null ? _errorView(text) : _progressView(text),
        ),
      ),
    );
  }

  Widget _progressView(TextTheme text) => Column(children: [
        const Spacer(),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.lilac,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 3),
          ),
          child: const Icon(Icons.checkroom, size: 60, color: AppColors.ink),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(begin: const Offset(0.92, 0.92), end: const Offset(1.05, 1.05), duration: 700.ms),
        const SizedBox(height: 28),
        Text('Getting you dressed up…', style: text.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (_step + 1) / (_steps.length + 1)),
            duration: const Duration(milliseconds: 600),
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 14,
              color: AppColors.bubblegum,
              backgroundColor: AppColors.white,
            ),
          ),
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < _steps.length; i++) _stepRow(i),
        const Spacer(),
        const Text('Your original photo is deleted after this.',
            style: TextStyle(color: AppColors.muted, fontSize: 13)),
      ]);

  Widget _stepRow(int i) {
    final done = i < _step;
    final current = i == _step;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppColors.mint : (current ? AppColors.butter : AppColors.white),
            border: Border.all(color: AppColors.ink, width: 2),
          ),
          child: done ? const Icon(Icons.check, size: 16, color: AppColors.ink) : null,
        ),
        const SizedBox(width: 12),
        Text(_steps[i],
            style: TextStyle(
              fontSize: 16,
              fontWeight: current ? FontWeight.w800 : FontWeight.w500,
              color: done || current ? AppColors.ink : AppColors.muted,
            )),
      ]),
    );
  }

  Widget _errorView(TextTheme text) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.sentiment_dissatisfied_outlined, size: 72, color: AppColors.ink)
            .animate()
            .shake(duration: 500.ms),
        const SizedBox(height: 16),
        Text('Oops!', style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: () => Navigator.of(context)
              .pushReplacement(MaterialPageRoute(builder: (_) => const CameraScreen())),
          child: const Text('Try another photo'),
        ),
      ]);
}
