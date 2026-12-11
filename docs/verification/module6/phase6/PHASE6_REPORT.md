# Module 6 (Stories & Poems) — Phase 6 report

Final frontend refinement, design consistency, integration testing and backend readiness. Date: 2026-12-11. Branch `feature/maryam-ui`; baseline `fb4812a`. Flutter 3.44.8 / Dart 3.12.2; Android emulator-5554 (1080×2400, no Urdu TTS voice).

> **The Module 6 frontend is complete; Module 6 as a whole is not.**
> Real AI stories, validation, AI quiz questions, backend narration, word highlighting, videos, illustrations and cloud sync remain deferred (see BACKEND_READINESS.md, MISSING_ASSETS.md and SRS_TRACEABILITY.md).

Companion documents:
- `DESIGN_COMPARISON.md`: the 10 designs mapped to Flutter, plus the consistency audit.
- `SRS_TRACEABILITY.md`: FR16–FR18, FR28.1, NFR and UI requirements, and conflicts.
- `MISSING_ASSETS.md`: illustrations and videos.
- `BACKEND_READINESS.md`: integration points.
- `emulator/` (17 screenshots), `stitch/` (10 full renders) and `emulator_attempts.txt`.

> **Publication note (first GitHub commit of Module 6).** Earlier evidence cited here (`phase2/` to `phase5/` screenshots and reports), the Stitch HTML in `design_reference/alif_*` and the manual preview launchers in `test/manual/` are kept in Maryam's local copy and are **not** in this commit. The design references will follow once their inclusion is agreed with Mah Noor. The renders in `stitch/` were made from that HTML.

## 1. Corrections implemented (approved C1–C4)

| # | Problem | Change | Files | Approved behaviour changed? | Tests |
|---|---|---|---|---|---|
| C1 | The disabled quiz Next button was 50% transparent yellow over green, so it looked olive | `StoriesBlockButton` draws a solid, flat (no raised edge) `surfaceContainerHigh` block with a muted label and icon when `onPressed` is null; the `Opacity` wrapper is removed. Enabled styles unchanged. Also applies to the one other nullable use (Create's Generate during its double-tap guard, for an instant) | `widgets/stories_parts.dart`, `story_quiz_screen.dart` | No (visual only; still announced as disabled) | 3 tests in `stories_phase6_test.dart` |
| C2 | On 320×568 and 360×640, Next sat below the screen edge once the feedback line appeared | After a **right** answer, Next is scrolled into view (`Scrollable.ensureVisible`, `AlifMotion.surfaceEnter`, instant with reduced motion). A wrong pick never moves the page | `story_quiz_screen.dart` | No | 3 tests (320×568, 360×640, wrong pick) |
| C3 | The quiz did not stop reading the question when the app went to the background (Reader and Player already did) | The quiz observes the app lifecycle: when not resumed, it stops its narrator and clears the "reading" status. It never creates a narrator just for this | `story_quiz_screen.dart` | No | 2 tests |
| C4 | Two Stitch wrong-answer options were ungrammatical | `نیلا گیند` → `نیلی گیند`; `ہرا پتہ` → `ہرا پتا`. Right answers unchanged; the file's comment records the deviation from Stitch | `assets/stories/stored_stories.json`; matching unused constant in `test/stories_phase5_test.dart` (`_wrong[2]`, data only, no assertion changed) | Content wording only (approved) | 1 test |

**Regression check.** Removing each fix makes its tests fail: 5 of the 9 tests fail with the fixes removed, and all pass with them. The fixes were restored and checked.

## 2. Automated verification

- `flutter analyze`: **No issues found.**
- `flutter test`: **118 passed, 0 failed.**

  | Test file | Tests |
  |---|---|
  | `widget_test` (Mah Noor) | 11 |
  | `foundation_widgets_test` (Mah Noor) | 10 |
  | `stories_test` | 8 |
  | `stories_phase3_test` | 25 |
  | `stories_phase4_test` | 13 |
  | `stories_phase5_test` | 42 |
  | `stories_phase6_test` | 9 |

- Mah Noor's two test files are byte-identical to `fb4812a`.

**Responsive scan (automated, not emulator).** A throwaway widget test, kept in the scratchpad and not added to the repo, opened every screen and both dialogs:
- Screens: Stories home (empty and filled), Saved Stories, Player, Create, Generating, My Stories, Reader, Story Completed dialog, Quiz (with wrong-answer feedback) and Test Completed dialog.
- Sizes: 320×568, 360×640, 390×844, 411×914 and 800×1280, each at text scale 1.0 and 1.3, with each page scrolled to the end.
- Result: no RenderFlex overflow or other Flutter error in any of the 10 runs. The only finding was Next below the edge on the two small phones, now fixed (C2).
- No physical tablet or small-phone emulator was used.

## 3. Android build and emulator journeys (production app)

`flutter build apk --debug` succeeded. The APK was installed with `adb install -r` (existing data kept) and run from the Module 1 launcher. The log showed no Flutter exceptions or errors.

| Journey | Steps verified | Result | Evidence |
|---|---|---|---|
| A: Predefined stories | Kids Home → Stories → Saved "See All" → card → Player ("coming soon") → recommended row swaps in place → on-screen Back → Saved Stories → **system Back** → Stories → **system Back** → Kids Home | Passed | p6_01–p6_04 |
| B: Story creation | Create → fox, blue, friendship → Generate → pending backend → labelled stored fallback ("تیار کہانی" with notice) → Reader → scenes → Story Completed → Start Test → disabled Next (C1) → wrong pick, gentle retry → right pick, Next enabled → finish → **2 / ۳** → "آگے بڑھیں" → Stories | Passed | p6_05, p6_07, p6_09–p6_13 |
| C: Previous stories | Stories → My Stories → card → Reader → finished → **replay** → Story Completed → new quiz, all right; Q3 shows corrected wording (C4) → **3 / ۳** → Stories | Passed | p6_14, p6_15, p6_16, p6_17 |
| D: Cancellation and errors | Reader Back during narration → My Stories; Quiz Back after one answer → finished Reader; nothing saved for that attempt; video unavailable → honest "coming soon" | Passed | p6_15, `emulator_attempts.txt`, p6_03 |
| D (state previews) | Create → Generating → Cancel; quiz Back while loading; quiz source unavailable → Retry | These states cannot be reached in the production app while the backend is pending (it fails at once and stored questions load at once). They are covered by widget tests (phase 3 and phase 5) and by the earlier manual-launcher screenshots (`phase3/emulator/p3_generating_cancelled.png`, `phase5/emulator/`) | Partially verified on device |
| E: Child isolation and restart | Force-stop → relaunch → pick Zara → Stories bank empty → My Stories empty; stored data read after restart | Passed | p6_18, p6_19, `emulator_attempts.txt` |

The Generating screen was not captured in Phase 6: in the production app it is replaced within a frame by the fallback Reader. Its genuine screenshots are in `phase3/emulator/`.

## 4. Status summary

| Category | Items |
|---|---|
| **Fully implemented and verified** | Navigation of all 8 screens and 2 dialogs; Create options and summary; FR28.1 fallback with labelling; Reader scene flow, bookmark, completion dialog; quiz retry, first-try scoring, stars, saving per attempt; per-child history and isolation; restart persistence; Player "coming soon" and fullscreen orientation (Phase 2); C1–C4 |
| **Implemented, partially verified** | Urdu narration with device TTS (**Urdu voice playback not verified**: no voice on the emulator); tablet layouts (automated tests only); video playback (no media to play) |
| **Temporary stored-story fallback** | One team-written story "طوطے کا پیلا سفر" with 3 questions, always labelled stored, never AI |
| **Missing assets** | 7 illustrations, the dancing parrot and 6 videos (MISSING_ASSETS.md) |
| **Test-only functionality** | `test/manual/generating_preview_main.dart`, `test/manual/quiz_states_preview_main.dart` (manual state previews; not in production navigation) |
| **Deferred backend** | AI generation, vocabulary and safety validation, illustrations, MMS-TTS narration, word highlighting, AI questions per attempt, cloud history, attempt ids and idempotency, streaming and download for offline use, Module 8 progress (BACKEND_READINESS.md) |
| **Outstanding SRS items** | FR16.1 level filtering; FR16.2 streaming; FR16.3; FR17.1–17.3 (highlighting); FR17.4 real Urdu voice; FR17.5 videos and Module 8; FR18.1 picture or audio options and generation; FR18.2 spoken correct answer; UI-3; USE-1 audio for all instructions |
| **Unresolved conflicts (for your decision)** | C-1 to C-5 in SRS_TRACEABILITY.md |

## 5. Decisions made without explicit guidance

1. **C1 colours:** `surfaceContainerHigh` fill, `outlineVariant` border and edge, `onSurfaceVariant` label, `outline` icon, flat (pressed-depth) block. The audit described this as "light cream"; the actual token is a pale grey-green from the existing palette.
2. **C1 scope:** the disabled style lives in `StoriesBlockButton`, so it also applies to Create's Generate while its double-tap guard is active.
3. **C2:** it scrolls only after a right answer, aligned to keep Next visible at the bottom, with no scroll on a wrong pick.
4. **C3:** any non-resumed state stops the question audio; nothing resumes it automatically (the child can tap the speaker again).
5. **Responsive text scales:** 1.0 and 1.3 were used as the "reasonable accessibility settings".

## 6. Remaining defects and limitations

- No known frontend defects.
- **Limitations:**
  - Urdu voice playback is unverified.
  - SharedPreferences is not transactional and nothing syncs to the cloud.
  - Illustrations and videos are missing.
  - AI stories have no quiz until the backend exists.
  - There is no physical tablet verification.
  - The Generating screen cannot be shown in the production app while the backend is pending.
- **Module 1 observation (not changed):** in the 320×568 and 1.3× text runs, Choose a Child's "Tap to Play" starts below the fold. This is Mah Noor's screen, reported only.

## 7. Git and protection audit (read-only)

| Item | Result |
|---|---|
| Branch, HEAD | `feature/maryam-ui` at `fb4812a` (no commits of Module 6 yet) |
| Remote | `origin` = `github.com/Mahnoor-Fatimaa/ALIF-Urdu-Learning-App` |
| `git fetch origin` (references only) | `origin/main` is still `fb4812a`. **No new commits from Mah Noor.** The only remote branch is `main` |
| Staged | Nothing |
| Stashes | `stash@{0}` "Maryam local VS Code settings backup", `stash@{1}` "Maryam local files before Module 1 integration", both intact |
| Shared files vs `fb4812a` (and `origin/main`, identical) | `app.dart` +20/−9 (optional `stories` parameter, `StoriesScope` wrapper; the existing `MaterialApp` block only re-indented inside it); `main.dart` +7/−1 (builds `StoriesServices.local`); `app_routes.dart` +29 (8 constants); `app_router.dart` +18 (imports and 8 cases); `kids_home_screen.dart` +9/−1 (Stories card opens `/stories`; others still "Opening …"); `pubspec.yaml` +5 (`video_player`, 3 asset folders); `pubspec.lock` +56/−0 (only `video_player*`, `html`, `csslib` added; no existing pin changed); macOS registrant +2 (genuine `video_player`) |
| Line-ending-only | `linux/flutter/generated_plugin_registrant.cc`, `linux/flutter/generated_plugins.cmake`, `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake` (no change with `--ignore-cr-at-eol`) |
| Untouched | All other Module 1 screens, services, models, widgets, theme, assets, tests, and the Android, Gradle, Firebase and SDK configuration |
| Merge conflicts | None possible: `origin/main` has not moved since the baseline |
