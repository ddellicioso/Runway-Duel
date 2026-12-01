import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Placeholder drawings until your own head PNGs are added.
///
/// The avatar head is made of 2 layers, exactly like your drawing plan:
///   1. head base  = assets/heads/<style>.png   (face shape + hair + accessory)
///   2. face       = assets/faces/<expression>.png (eyes + mouth)
/// If a PNG is missing, these painters draw a simple version instead.

enum AvatarFace { neutral, smug, panic, fainted }

const headStyles = ['classic', 'cat_ears', 'frog_hat', 'sleepy', 'dramatic'];

const headStyleLabels = {
  'classic': 'Classic',
  'cat_ears': 'Cat ears',
  'frog_hat': 'Frog hat',
  'sleepy': 'Sleepy',
  'dramatic': 'Dramatic',
};

Paint _fill(Color c) => Paint()..color = c;
Paint _line(double w) => Paint()
  ..color = AppColors.ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class HeadBasePainter extends CustomPainter {
  HeadBasePainter(this.style);
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final lw = s * 0.035;
    final center = Offset(s / 2, s * 0.56);
    final r = s * 0.36;

    void outlined(void Function(Paint p) draw, Color color) {
      draw(_fill(color));
      draw(_line(lw));
    }

    // Behind the head
    switch (style) {
      case 'classic':
        for (final x in [0.2, 0.8]) {
          outlined((p) => canvas.drawCircle(Offset(s * x, s * 0.28), s * 0.12, p), AppColors.hair);
        }
      case 'cat_ears':
        for (final dir in [-1, 1]) {
          final path = Path()
            ..moveTo(s / 2 + dir * s * 0.12, s * 0.28)
            ..lineTo(s / 2 + dir * s * 0.36, s * 0.06)
            ..lineTo(s / 2 + dir * s * 0.34, s * 0.42)
            ..close();
          outlined((p) => canvas.drawPath(path, p), AppColors.lilac);
          final inner = Path()
            ..moveTo(s / 2 + dir * s * 0.19, s * 0.28)
            ..lineTo(s / 2 + dir * s * 0.33, s * 0.14)
            ..lineTo(s / 2 + dir * s * 0.31, s * 0.34)
            ..close();
          canvas.drawPath(inner, _fill(AppColors.bubblegum));
        }
    }

    // Face circle
    outlined((p) => canvas.drawCircle(center, r, p), AppColors.skin);

    // Hair cap (chord over the top of the head)
    if (style != 'frog_hat') {
      final rect = Rect.fromCircle(center: center, radius: r);
      outlined((p) => canvas.drawArc(rect, math.pi + 0.35, math.pi - 0.7, false, p), AppColors.hair);
    }

    // In front of the head
    switch (style) {
      case 'frog_hat':
        const green = Color(0xFF8FCB9B);
        final dome = Rect.fromCircle(center: center, radius: r * 1.08);
        outlined((p) => canvas.drawArc(dome, math.pi + 0.25, math.pi - 0.5, false, p), green);
        for (final dir in [-1, 1]) {
          final eye = Offset(s / 2 + dir * s * 0.16, s * 0.18);
          outlined((p) => canvas.drawCircle(eye, s * 0.09, p), green);
          outlined((p) => canvas.drawCircle(eye, s * 0.05, p), AppColors.white);
          canvas.drawCircle(eye, s * 0.02, _fill(AppColors.ink));
        }
      case 'sleepy':
        final cap = Path()
          ..moveTo(s * 0.2, s * 0.32)
          ..quadraticBezierTo(s * 0.5, s * 0.12, s * 0.8, s * 0.32)
          ..lineTo(s * 0.92, s * 0.06)
          ..close();
        outlined((p) => canvas.drawPath(cap, p), AppColors.babyBlue);
        outlined((p) => canvas.drawCircle(Offset(s * 0.92, s * 0.06), s * 0.06, p), AppColors.butter);
      case 'dramatic':
        for (final dir in [-1, 1]) {
          final wing = Path()
            ..moveTo(s / 2, s * 0.2)
            ..lineTo(s / 2 + dir * s * 0.26, s * 0.06)
            ..lineTo(s / 2 + dir * s * 0.26, s * 0.32)
            ..close();
          outlined((p) => canvas.drawPath(wing, p), AppColors.butter);
        }
        outlined((p) => canvas.drawCircle(Offset(s / 2, s * 0.2), s * 0.06, p), AppColors.peach);
    }
  }

  @override
  bool shouldRepaint(HeadBasePainter old) => old.style != style;
}

class FacePainter extends CustomPainter {
  FacePainter(this.face);
  final AvatarFace face;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final lw = s * 0.03;
    final eyeY = s * 0.6;
    final left = Offset(s * 0.39, eyeY);
    final right = Offset(s * 0.61, eyeY);
    final mouth = Offset(s / 2, s * 0.73);

    if (face != AvatarFace.fainted) {
      for (final x in [0.27, 0.73]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(s * x, s * 0.7), width: s * 0.11, height: s * 0.055),
          _fill(AppColors.bubblegum),
        );
      }
    }

    switch (face) {
      case AvatarFace.neutral:
        canvas.drawCircle(left, s * 0.035, _fill(AppColors.ink));
        canvas.drawCircle(right, s * 0.035, _fill(AppColors.ink));
        canvas.drawArc(Rect.fromCenter(center: mouth, width: s * 0.12, height: s * 0.08), 0.2, math.pi - 0.4,
            false, _line(lw));
      case AvatarFace.smug:
        for (final e in [left, right]) {
          canvas.drawArc(Rect.fromCenter(center: e, width: s * 0.1, height: s * 0.07), math.pi, math.pi,
              false, _line(lw));
        }
        final smirk = Path()
          ..moveTo(mouth.dx - s * 0.07, mouth.dy)
          ..quadraticBezierTo(mouth.dx + s * 0.02, mouth.dy + s * 0.04, mouth.dx + s * 0.08, mouth.dy - s * 0.03);
        canvas.drawPath(smirk, _line(lw));
      case AvatarFace.panic:
        for (final e in [left, right]) {
          canvas.drawCircle(e, s * 0.06, _fill(AppColors.white));
          canvas.drawCircle(e, s * 0.06, _line(lw * 0.8));
          canvas.drawCircle(e, s * 0.02, _fill(AppColors.ink));
        }
        canvas.drawOval(Rect.fromCenter(center: mouth.translate(0, s * 0.02), width: s * 0.08, height: s * 0.1),
            _fill(AppColors.ink));
        final drop = Path()
          ..moveTo(s * 0.82, s * 0.42)
          ..quadraticBezierTo(s * 0.88, s * 0.52, s * 0.82, s * 0.54)
          ..quadraticBezierTo(s * 0.76, s * 0.52, s * 0.82, s * 0.42);
        canvas.drawPath(drop, _fill(AppColors.babyBlue));
      case AvatarFace.fainted:
        final d = s * 0.04;
        for (final e in [left, right]) {
          canvas.drawLine(e.translate(-d, -d), e.translate(d, d), _line(lw));
          canvas.drawLine(e.translate(-d, d), e.translate(d, -d), _line(lw));
        }
        final wave = Path()..moveTo(mouth.dx - s * 0.08, mouth.dy);
        for (var i = 0; i < 4; i++) {
          final x = mouth.dx - s * 0.08 + s * 0.04 * (i + 1);
          wave.quadraticBezierTo(x - s * 0.02, mouth.dy + (i.isEven ? -1 : 1) * s * 0.025, x, mouth.dy);
        }
        canvas.drawPath(wave, _line(lw * 0.9));
    }
  }

  @override
  bool shouldRepaint(FacePainter old) => old.face != face;
}

/// Drawn body for fighters without a photo yet.
class PlaceholderBodyPainter extends CustomPainter {
  PlaceholderBodyPainter({this.top = AppColors.lilac, this.bottom = AppColors.babyBlue});
  final Color top;
  final Color bottom;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final lw = h * 0.012;
    final cx = w / 2;
    void box(Rect r, Color c, [double radius = 0.04]) {
      final rr = RRect.fromRectAndRadius(r, Radius.circular(h * radius));
      canvas.drawRRect(rr, _fill(c));
      canvas.drawRRect(rr, _line(lw));
    }

    final bw = math.min(w * 0.7, h * 0.32);
    box(Rect.fromLTWH(cx - bw * 0.3, h * 0.88, bw * 0.28, h * 0.1), AppColors.ink, 0.02);
    box(Rect.fromLTWH(cx + bw * 0.02, h * 0.88, bw * 0.28, h * 0.1), AppColors.ink, 0.02);
    box(Rect.fromLTWH(cx - bw * 0.28, h * 0.4, bw * 0.22, h * 0.5), AppColors.skin, 0.01);
    box(Rect.fromLTWH(cx + bw * 0.06, h * 0.4, bw * 0.22, h * 0.5), AppColors.skin, 0.01);
    box(Rect.fromLTWH(cx - bw * 0.42, h * 0.36, bw * 0.84, h * 0.26), bottom);
    box(Rect.fromLTWH(cx - bw * 0.5, 0, bw, h * 0.42), top, 0.06);
  }

  @override
  bool shouldRepaint(PlaceholderBodyPainter old) => old.top != top || old.bottom != bottom;
}
