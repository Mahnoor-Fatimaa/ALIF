import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../models/child_avatar.dart';
import 'custom_avatar_painter.dart';

/// A round avatar picture with a coloured ring, as used for child cards
/// (80px), list rows (56px), the Kids Home mascot (96px) and the profile
/// header. Shows [image] when given, otherwise [child] (e.g. a drawn
/// custom avatar).
class AlifAvatar extends StatelessWidget {
  const AlifAvatar({
    super.key,
    this.image,
    this.child,
    this.size = 80,
    this.borderColor = AlifColors.sunnyYellow,
    this.borderWidth = 4,
    this.background = AlifColors.surfaceContainerLowest,
    this.semanticLabel,
  }) : assert(image != null || child != null);

  final ImageProvider? image;
  final Widget? child;
  final double size;
  final Color borderColor;
  final double borderWidth;
  final Color background;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final inner = image != null
        ? Image(
            image: image!,
            fit: BoxFit.cover,
            semanticLabel: semanticLabel,
            gaplessPlayback: true,
          )
        : child!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      // The ring is painted over the picture, as a CSS border would be.
      // (A zero-width border would still paint a hairline, so skip it.)
      foregroundDecoration: borderWidth <= 0
          ? null
          : BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: borderWidth),
            ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}

/// An [ImageProvider] for a bundled avatar decoded at [logicalSize] for the
/// current screen density, so 1024px source images don't waste memory.
ImageProvider avatarImage(
  BuildContext context,
  String asset, {
  double logicalSize = 96,
}) {
  final dpr = MediaQuery.devicePixelRatioOf(context);
  return ResizeImage(
    AssetImage(asset),
    width: (logicalSize * dpr).round(),
    policy: ResizeImagePolicy.fit,
  );
}

/// A child's avatar in a ring: the preset picture, or the drawn custom
/// avatar.
class ChildAvatarCircle extends StatelessWidget {
  const ChildAvatarCircle({
    super.key,
    required this.avatar,
    this.size = 80,
    this.borderColor = AlifColors.sunnyYellow,
    this.borderWidth = 4,
    this.background = AlifColors.surfaceContainerLowest,
    this.semanticLabel,
  });

  final ChildAvatar avatar;
  final double size;
  final Color borderColor;
  final double borderWidth;
  final Color background;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final a = avatar;
    return switch (a) {
      PresetAvatar(:final preset) => AlifAvatar(
          image: avatarImage(context, preset.asset, logicalSize: size),
          size: size,
          borderColor: borderColor,
          borderWidth: borderWidth,
          background: background,
          semanticLabel: semanticLabel ?? '${preset.label} avatar',
        ),
      CustomAvatarChoice(:final avatar) => AlifAvatar(
          size: size,
          borderColor: borderColor,
          borderWidth: borderWidth,
          background: background,
          child: CustomAvatarView(avatar: avatar),
        ),
    };
  }
}
