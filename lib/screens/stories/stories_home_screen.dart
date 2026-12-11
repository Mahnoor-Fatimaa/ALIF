import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/stories/generated_story.dart';
import '../../models/stories/story_video.dart';
import '../../services/stories/stories_scope.dart';
import '../../state/session_scope.dart';
import '../../widgets/screen_parts.dart';
import '../../widgets/toy_block.dart';
import 'widgets/stories_parts.dart';
import 'widgets/story_cards.dart';

/// Module 6 landing: Stories & Poems (Stitch `alif_stories_poems`).
///
/// * Saved Stories: the first two library items; "See All" opens Saved
///   Stories and a card opens the video player.
/// * Create Your Own Story: "Create AI Story" opens Create AI Story.
/// * AI Stories Bank: the child's latest generated stories ("My
///   Stories"); "See All" opens the story history.
class StoriesHomeScreen extends StatefulWidget {
  const StoriesHomeScreen({super.key});

  @override
  State<StoriesHomeScreen> createState() => _StoriesHomeScreenState();
}

class _StoriesHomeScreenState extends State<StoriesHomeScreen> {
  Future<List<StoryVideo>>? _library;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library ??= StoriesScope.of(context).library.loadAll();
  }

  void _openSaved() => Navigator.of(context).pushNamed(AppRoutes.savedStories);

  void _openVideo(StoryVideo story) => Navigator.of(
    context,
  ).pushNamed(AppRoutes.storyPlayer, arguments: story.id);

  void _openCreate() => Navigator.of(context).pushNamed(AppRoutes.createStory);

  void _openStory(GeneratedStory story) => Navigator.of(
    context,
  ).pushNamed(AppRoutes.storyReader, arguments: story.id);

  void _openHistory() =>
      Navigator.of(context).pushNamed(AppRoutes.storyHistory);

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoriesHeader(
              onBack: () => Navigator.of(context).maybePop(),
              pill: const StoriesPill(
                icon: Symbols.menu_book,
                label: 'کہانیاں اور نظمیں',
              ),
              bottom: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stories & Poems',
                          style: AlifText.headlineLgMobile(),
                        ),
                        const SizedBox(height: AlifSpacing.gutterXs),
                        Text(
                          'Read saved tales or create your own!',
                          style: AlifText.bodyMd(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AlifSpacing.gutterMd),
                  const MascotCircle(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlifSpacing.pageMargin,
                vertical: AlifSpacing.gutterLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionTitle(title: 'Saved Stories', onSeeAll: _openSaved),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  FutureBuilder<List<StoryVideo>>(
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
                        return const SizedBox(
                          height: 96,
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
                        stories: items.take(2).toList(),
                        onOpen: _openVideo,
                      );
                    },
                  ),
                  const SizedBox(height: AlifSpacing.gutterLg),
                  _CreateStoryCard(onCreate: _openCreate),
                  const SizedBox(height: AlifSpacing.gutterLg),
                  _SectionTitle(
                    title: 'AI Stories Bank',
                    onSeeAll: _openHistory,
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  ListenableBuilder(
                    listenable: StoriesScope.of(context).history,
                    builder: (context, _) {
                      final childId = SessionScope.of(
                        context,
                      ).selectedChild?.id;
                      final stories = childId == null
                          ? const <GeneratedStory>[]
                          : StoriesScope.of(
                              context,
                            ).history.storiesFor(childId);
                      if (stories.isEmpty) {
                        return const StoriesMessageCard(
                          icon: Symbols.auto_awesome,
                          message:
                              'ابھی آپ کی کوئی کہانی نہیں۔ اپنی پہلی کہانی بنائیں!',
                        );
                      }
                      return Column(
                        children: [
                          for (final (i, story) in stories.take(2).indexed) ...[
                            if (i > 0)
                              const SizedBox(height: AlifSpacing.gutterSm),
                            StoryBankRow(
                              story: story,
                              onTap: () => _openStory(story),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White section heading with a "See All" chip.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AlifText.headlineMd(color: AlifColors.onPrimary),
          ),
        ),
        SeeAllChip(onTap: onSeeAll),
      ],
    );
  }
}

/// The yellow "Create Your Own Story" card.
class _CreateStoryCard extends StatelessWidget {
  const _CreateStoryCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return ToyBlockCard(
      color: AlifColors.sunnyYellow,
      radius: AlifRadius.xl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AlifColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Symbols.auto_awesome,
                  color: AlifColors.sunnyYellow,
                  fill: 1,
                ),
              ),
              const SizedBox(width: AlifSpacing.gutterSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Your Own Story', style: AlifText.titleMd()),
                    Text('AI Generated Stories', style: AlifText.labelSm()),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          Text(
            'Pick a hero, place, and Urdu letter to make your own story!',
            style: AlifText.bodyMd(),
          ),
          const SizedBox(height: AlifSpacing.gutterSm),
          StoriesBlockButton(
            icon: Symbols.auto_awesome,
            label: 'Create AI Story',
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}
