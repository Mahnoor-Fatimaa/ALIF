import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../models/stories/generated_story.dart';
import '../../services/stories/stories_scope.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import 'widgets/stories_parts.dart';
import 'widgets/story_cards.dart';

/// My Stories: the selected child's created stories (Stitch
/// `alif_ai_story_history`), newest first. A card opens the saved story in
/// the reader; it is never generated again.
///
/// Only the selected child's history is read, so children never see each
/// other's stories. [now] is for tests; the screen uses the clock.
class StoryHistoryScreen extends StatelessWidget {
  const StoryHistoryScreen({super.key, this.now});

  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final history = StoriesScope.of(context).history;
    final childId = SessionScope.of(context).selectedChild?.id;
    return AlifScaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoriesHeader(
              onBack: () => Navigator.of(context).maybePop(),
              pill: const StoriesPill(
                icon: Symbols.history,
                iconColor: AlifColors.sunnyYellow,
                label: 'پرانی کہانیاں',
              ),
              bottom: const Row(
                children: [
                  MascotCircle(),
                  SizedBox(width: AlifSpacing.gutterMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        UrduText('آپ کی کہانیاں', size: 28),
                        // Room for the Nastaliq descenders of the title.
                        SizedBox(height: AlifSpacing.gutterMd),
                        UrduText(
                          'پہلے بنائی گئی کہانیاں دوبارہ سنیں',
                          size: 14,
                        ),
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
              child: ListenableBuilder(
                listenable: history,
                builder: (context, _) {
                  final stories = childId == null
                      ? const <GeneratedStory>[]
                      : history.storiesFor(childId);
                  if (stories.isEmpty) {
                    return StoriesMessageCard(
                      icon: Symbols.auto_awesome,
                      message:
                          'ابھی آپ کی کوئی کہانی نہیں۔ اپنی پہلی کہانی بنائیں!',
                      action: StoriesBlockButton(
                        icon: Symbols.auto_awesome,
                        label: 'Create AI Story',
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.createStory),
                      ),
                    );
                  }
                  final today = (now ?? DateTime.now)();
                  return _HistoryGrid(
                    stories: stories,
                    now: today,
                    onOpen: (story) => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.storyReader, arguments: story.id),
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

/// `grid grid-cols-2 gap-gutter-md items-stretch`: rows as tall as their
/// tallest card.
class _HistoryGrid extends StatelessWidget {
  const _HistoryGrid({
    required this.stories,
    required this.now,
    required this.onOpen,
  });

  final List<GeneratedStory> stories;
  final DateTime now;
  final ValueChanged<GeneratedStory> onOpen;

  @override
  Widget build(BuildContext context) {
    const gap = AlifSpacing.gutterMd;
    Widget cell(int i) => i < stories.length
        ? HistoryStoryCard(
            story: stories[i],
            now: now,
            onTap: () => onOpen(stories[i]),
          )
        : const SizedBox.shrink();
    return Column(
      children: [
        for (var i = 0; i < stories.length; i += 2) ...[
          if (i > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cell(i)),
                const SizedBox(width: gap),
                Expanded(child: cell(i + 1)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
