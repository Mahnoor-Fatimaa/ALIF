import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/alif_colors.dart';
import '../core/theme/alif_spacing.dart';
import '../core/theme/alif_typography.dart';
import '../models/child_profile.dart';
import 'alif_avatar.dart';
import 'toy_block.dart';

/// The 80px avatar (green ring) and white summary card shown in the yellow
/// header of Child Profile (8) and Edit Child (15): "Sarah's Profile",
/// "Age 6 · Grade 1".
class ChildSummaryRow extends StatelessWidget {
  const ChildSummaryRow({super.key, required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ChildAvatarCircle(
          avatar: child.avatar,
          size: 80,
          borderColor: AlifColors.primary,
          semanticLabel: "${child.name}'s avatar",
        ),
        const SizedBox(width: AlifSpacing.gutterMd),
        Expanded(
          child: ToyBlockCard(
            radius: AlifRadius.lg,
            padding: const EdgeInsets.symmetric(
              horizontal: AlifSpacing.gutterMd,
              vertical: AlifSpacing.gutterSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    "${child.name}'s Profile",
                    style: AlifText.titleLg(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: AlifSpacing.gutterXs),
                Text(
                  child.ageAndGrade,
                  style: AlifText.bodyMd(color: AlifColors.onSurfaceVariant)
                      .copyWith(
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
