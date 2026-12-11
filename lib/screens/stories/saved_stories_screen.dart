import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../models/stories/story_video.dart';
import '../../services/stories/stories_scope.dart';
import '../../widgets/screen_parts.dart';
import 'widgets/stories_parts.dart';
import 'widgets/story_cards.dart';

/// Saved Stories: the pre-made story library (Stitch `alif_saved_stories`,
/// SRS FR16.1). Tapping a card opens the video player.
class SavedStoriesScreen extends StatefulWidget {
  const SavedStoriesScreen({super.key});

  @override
  State<SavedStoriesScreen> createState() => _SavedStoriesScreenState();
}

class _SavedStoriesScreenState extends State<SavedStoriesScreen> {
  Future<List<StoryVideo>>? _library;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library ??= StoriesScope.of(context).library.loadAll();
  }

  void _open(StoryVideo story) => Navigator.of(
    context,
  ).pushNamed(AppRoutes.storyPlayer, arguments: story.id);

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoriesHeader(
              onBack: () => Navigator.of(context).maybePop(),
              pill: const StoriesPill(icon: Symbols.bookmarks, label: 'محفوظ'),
              bottom: const Row(
                children: [
                  MascotCircle(),
                  SizedBox(width: AlifSpacing.gutterMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        UrduText('محفوظ کہانیاں', size: 28),
                        SizedBox(height: AlifSpacing.gutterSm),
                        UrduText('پڑھیں اور سنیں', size: 14),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlifSpacing.pageMargin,
                vertical: AlifSpacing.gutterLg,
              ),
              child: FutureBuilder<List<StoryVideo>>(
                future: _library,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const StoriesMessageCard(
                      icon: Symbols.error,
                      message: 'کہانیاں کھُل نہیں سکیں',
                    );
                  }
                  final items = snap.data;
                  if (items == null) {
                    return const Padding(
                      padding: EdgeInsets.all(AlifSpacing.gutterXl),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AlifColors.sunnyYellow,
                        ),
                      ),
                    );
                  }
                  if (items.isEmpty) {
                    return const StoriesMessageCard(
                      icon: Symbols.menu_book,
                      message: 'ابھی کوئی کہانی موجود نہیں',
                    );
                  }
                  return StoryGrid(
                    stories: items,
                    urduMeta: true,
                    gap: AlifSpacing.gutterMd,
                    onOpen: _open,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
