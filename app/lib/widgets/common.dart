import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';

/// Card with the Ink "sticker" outline.
class InkCard extends StatelessWidget {
  const InkCard({
    super.key,
    required this.child,
    this.color = AppColors.white,
    this.padding = const EdgeInsets.all(16),
    this.borderWidth = 2.5,
    this.radius = 18,
  });

  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double borderWidth;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.ink, width: borderWidth),
        ),
        child: child,
      );
}

/// Small rounded label, e.g. "LIVE", "WON", "1,240 pts".
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.white, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.ink, width: 2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: AppColors.ink), const SizedBox(width: 4)],
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink)),
        ]),
      );
}

/// The duel question + a hint on what to judge (fix from Petra's user test).
class QuestionCard extends StatelessWidget {
  const QuestionCard(this.category, {super.key, this.label});
  final CategoryInfo category;
  final String? label;

  @override
  Widget build(BuildContext context) => InkCard(
        color: AppColors.butter,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(children: [
          if (label != null)
            Text(label!,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.muted)),
          Text(category.question,
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(category.hint,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ]),
      );
}

/// Rounded box with an Ink border that never gets cut off.
///
/// (A Container with a border + clip paints its inside OVER the border at the
/// curves, which looked cut off. Here the border is a separate ink layer and
/// the inside is clipped a bit smaller, so the curve always stays clean.)
class InkClip extends StatelessWidget {
  const InkClip({
    super.key,
    required this.child,
    this.radius = 999,
    this.borderWidth = 2.5,
    this.color = AppColors.white,
  });

  final Widget child;
  final double radius;
  final double borderWidth;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(borderWidth),
        decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(radius)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(0, radius - borderWidth)),
          child: ColoredBox(color: color, child: child),
        ),
      );
}

/// Two-colour bar that grows to the vote split (Instagram poll style).
class VoteSplitBar extends StatelessWidget {
  const VoteSplitBar({
    super.key,
    required this.percentLeft,
    this.leftColor = AppColors.bubblegum,
    this.rightColor = AppColors.babyBlue,
    this.height = 22,
  });

  final int percentLeft;
  final Color leftColor;
  final Color rightColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity, // always full width, also inside left-aligned columns
      height: height,
      child: InkClip(
        color: rightColor,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.5, end: percentLeft / 100),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0.0, 1.0).toDouble(),
            child: ColoredBox(color: leftColor, child: const SizedBox.expand()),
          ),
        ),
      ),
    );
  }
}

/// Thin progress bar with the same clean Ink border.
class InkProgressBar extends StatelessWidget {
  const InkProgressBar({super.key, required this.value, this.color = AppColors.bubblegum, this.height = 14});
  final double value; // 0..1
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity, // always full width, also inside left-aligned columns
        height: height,
        child: InkClip(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: ColoredBox(color: color, child: const SizedBox.expand()),
            ),
          ),
        ),
      );
}

/// A number that counts up (points, percentages).
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.style, this.prefix = '', this.suffix = ''});
  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text('$prefix$v$suffix', style: style),
      );
}

/// Placeholder for the announcer bird. Swap for a Rive animation later
/// (idle -> shocked -> cheering), like Duolingo's characters.
class AnnouncerBird extends StatelessWidget {
  const AnnouncerBird(this.line, {super.key, this.excited = false});
  final String line;
  final bool excited;

  @override
  Widget build(BuildContext context) {
    Widget bird = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.butter,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: 2.5),
      ),
      child: const Icon(Icons.flutter_dash, color: AppColors.ink, size: 32),
    );
    bird = excited
        ? bird.animate(onPlay: (c) => c.repeat()).shake(hz: 3, duration: 900.ms)
        : bird.animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -4, duration: 700.ms);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      bird,
      const SizedBox(width: 10),
      Expanded(
        child: InkCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          radius: 14,
          child: Text('"$line"', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ).animate(key: ValueKey(line)).fadeIn(duration: 250.ms).slideX(begin: -0.08),
      ),
    ]);
  }
}

String formatPoints(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

String formatTimeLeft(int seconds) {
  if (seconds <= 0) return 'ending…';
  if (seconds < 60) return '${seconds}s left';
  final m = seconds ~/ 60;
  return m < 60 ? '$m min left' : '${m ~/ 60} h ${m % 60} min left';
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
