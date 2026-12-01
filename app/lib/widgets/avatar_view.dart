import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import 'head_painters.dart';

enum AvatarPose {
  /// Standing still (lists, small previews)
  still,

  /// Head bobbles a little (default)
  idle,

  /// Victory bounce, smug face
  win,

  /// Dramatic faint: falls over sideways, x x eyes
  lose,
}

/// A fighter = body layer (from the server) + drawn head layer (in the app).
/// Because the head is a separate layer, it can bobble, swap and change face.
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.height,
    this.bodyUrl,
    this.headStyle = 'classic',
    this.neckX = 0.5,
    this.face,
    this.pose = AvatarPose.idle,
    this.heroTag,
  });

  AvatarView.fighter(
    FighterInfo f, {
    super.key,
    required this.height,
    this.face,
    this.pose = AvatarPose.idle,
    this.heroTag,
  })  : bodyUrl = f.bodyUrl,
        headStyle = f.headStyle,
        neckX = f.neckX;

  final double height;
  final String? bodyUrl;
  final String headStyle;
  final double neckX;
  final AvatarFace? face;
  final AvatarPose pose;

  /// Same tag on two screens = the avatar flies between them (Hero).
  final Object? heroTag;

  AvatarFace get _face =>
      face ??
      switch (pose) {
        AvatarPose.win => AvatarFace.smug,
        AvatarPose.lose => AvatarFace.fainted,
        _ => AvatarFace.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final width = height * 0.6;
    final headSize = height * 0.34;
    final bodyTop = headSize * 0.8;
    final bodyHeight = height - bodyTop;
    final headLeft = (width - headSize) / 2 + (neckX - 0.5) * bodyHeight * 0.4;

    Widget head = SizedBox.square(
      dimension: headSize,
      child: Stack(fit: StackFit.expand, children: [
        Image.asset(
          'assets/heads/$headStyle.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stack) => CustomPaint(painter: HeadBasePainter(headStyle)),
        ),
        Image.asset(
          'assets/faces/${_face.name}.png',
          fit: BoxFit.contain,
          errorBuilder: (context, error, stack) => CustomPaint(painter: FacePainter(_face)),
        ),
      ]),
    );

    if (pose == AvatarPose.idle || pose == AvatarPose.win) {
      head = head
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .rotate(
            begin: -0.02,
            end: 0.02,
            duration: pose == AvatarPose.win ? 300.ms : 1100.ms,
            curve: Curves.easeInOut,
            alignment: Alignment.bottomCenter,
          );
    }

    Widget avatar = SizedBox(
      width: width,
      height: height,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          top: bodyTop,
          left: 0,
          right: 0,
          height: bodyHeight,
          child: _Body(url: bodyUrl),
        ),
        Positioned(top: 0, left: headLeft, child: head),
      ]),
    );

    switch (pose) {
      case AvatarPose.win:
        avatar = avatar
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .moveY(begin: 0, end: -height * 0.06, duration: 380.ms, curve: Curves.easeOut);
      case AvatarPose.lose:
        avatar = avatar.animate().rotate(
              begin: 0,
              end: 0.23,
              duration: 900.ms,
              delay: 300.ms,
              curve: Curves.bounceOut,
              alignment: Alignment.bottomCenter,
            );
      case AvatarPose.idle:
      case AvatarPose.still:
        break;
    }

    if (heroTag != null) {
      avatar = Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: avatar));
    }
    return avatar;
  }
}

class _Body extends StatelessWidget {
  const _Body({this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = CustomPaint(painter: PlaceholderBodyPainter(), size: Size.infinite);
    if (url == null) return placeholder;
    return Image.network(
      url!,
      fit: BoxFit.contain,
      alignment: Alignment.topCenter,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Opacity(opacity: 0.4, child: placeholder)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fade(begin: 0.4, end: 1, duration: 600.ms),
      errorBuilder: (context, error, stack) => placeholder,
    );
  }
}

/// Small round avatar for lists (just the head).
class AvatarBadge extends StatelessWidget {
  const AvatarBadge({super.key, this.headStyle = 'classic', this.size = 40, this.background});
  final String headStyle;
  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.lilac,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: HeadBasePainter(headStyle)),
        CustomPaint(painter: FacePainter(AvatarFace.neutral)),
      ]),
    );
  }
}
