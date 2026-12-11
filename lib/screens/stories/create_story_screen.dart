import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/alif_colors.dart';
import '../../core/theme/alif_spacing.dart';
import '../../core/theme/alif_typography.dart';
import '../../models/stories/story_options.dart';
import '../../models/stories/story_request.dart';
import '../../state/session_scope.dart';
import '../../widgets/feedback_text.dart';
import '../../widgets/screen_parts.dart';
import 'widgets/option_tiles.dart';
import 'widgets/stories_parts.dart';

/// Create AI Story (Stitch `alif_create_ai_story`, SRS M16 "Make My
/// Story"): one character, one colour and one theme, then "Generate AI
/// Story" opens the Generating screen with a [StoryRequest].
///
/// The choices stay as they are when the child comes back here.
class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  StoryOptions _options = StoryOptions.defaults;
  bool _starting = false;

  void _pick(StoryOptions options) => setState(() => _options = options);

  Future<void> _generate() async {
    if (_starting) return; // one request at a time
    final child = SessionScope.read(context).selectedChild;
    if (child == null) {
      showAlifToast(context, 'Choose a child profile first.');
      return;
    }
    setState(() => _starting = true);
    try {
      await Navigator.of(context).pushNamed(
        AppRoutes.generatingStory,
        arguments: StoryRequest(
          childId: child.id,
          childName: child.name,
          options: _options,
        ),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlifScaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoriesHeader(
              onBack: () => Navigator.of(context).maybePop(),
              backLabel: 'Back to Stories',
              pill: const StoriesPill(
                icon: Symbols.auto_awesome,
                iconColor: AlifColors.sunnyYellow,
                label: 'نئی کہانی',
              ),
              padding: const EdgeInsets.all(AlifSpacing.pageMargin).copyWith(
                top: AlifSpacing.gutterMd,
                bottom: AlifSpacing.gutterMd,
              ),
              bottom: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create AI Story',
                          style: AlifText.headlineLgMobile(),
                        ),
                        const SizedBox(height: AlifSpacing.gutterXs),
                        Text(
                          'Pick your hero, colors & theme!',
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
                vertical: AlifSpacing.gutterMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SectionHeading(
                    title: '1. Character',
                    urdu: 'کردار چُنیں',
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  TileRow(
                    children: [
                      for (final c in StoryCharacter.values)
                        CharacterTile(
                          character: c,
                          selected: _options.character == c,
                          onTap: () => _pick(_options.copyWith(character: c)),
                        ),
                    ],
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const _SectionHeading(title: '2. Colors', urdu: 'رنگ چُنیں'),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  TileRow(
                    children: [
                      for (final c in StoryColor.values)
                        ColorTile(
                          color: c,
                          selected: _options.color == c,
                          onTap: () => _pick(_options.copyWith(color: c)),
                        ),
                    ],
                  ),
                  const SizedBox(height: AlifSpacing.gutterMd),
                  const _SectionHeading(
                    title: '3. Story Theme',
                    urdu: 'موضوع چُنیں',
                  ),
                  const SizedBox(height: AlifSpacing.gutterSm),
                  for (
                    var row = 0;
                    row < StoryTheme.values.length;
                    row += 2
                  ) ...[
                    if (row > 0) const SizedBox(height: AlifSpacing.gutterSm),
                    TileRow(
                      children: [
                        for (final t in StoryTheme.values.skip(row).take(2))
                          ThemeTile(
                            theme: t,
                            selected: _options.theme == t,
                            onTap: () => _pick(_options.copyWith(theme: t)),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(
                    height: AlifSpacing.gutterMd + AlifSpacing.gutterXs,
                  ),
                  StoriesBlockButton(
                    icon: Symbols.auto_awesome,
                    label: 'Generate AI Story',
                    style: StoriesButtonStyle.yellow,
                    onPressed: _starting ? null : _generate,
                  ),
                  const SizedBox(height: AlifSpacing.gutterXs),
                  Semantics(
                    liveRegion: true,
                    child: UrduMetaText(
                      [
                        'کردار: ${_options.character.urdu}',
                        'رنگ: ${_options.color.urdu}',
                        'موضوع: ${_options.theme.urdu}',
                      ],
                      size: 13,
                      color: AlifColors.onPrimary,
                      align: TextAlign.center,
                      maxLines: null,
                    ),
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

/// "1. Character" heading with its Urdu prompt on the right.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.urdu});

  final String title;
  final String urdu;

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
        const SizedBox(width: AlifSpacing.gutterSm),
        UrduText(urdu, size: 13, color: AlifColors.onPrimary),
      ],
    );
  }
}
