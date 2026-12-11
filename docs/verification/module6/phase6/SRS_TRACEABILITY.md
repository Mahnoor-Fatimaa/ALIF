# Module 6 — SRS traceability (Phase 6)

**Source.** `docs/ALIF-FYP-SRS-Updated ()_Claude.docx`, §1.7.6 FE-1–FE-6, Table 2.6 (event–response for AI stories), Tables 2.24–2.26 (FR16–FR18), FR28.1 and §3 non-functional and UI requirements. The FR statements are quoted exactly.

**Tests.** `test/stories_test.dart` (P2), `stories_phase3_test.dart`, `stories_phase4_test.dart`, `stories_phase5_test.dart` and `stories_phase6_test.dart`. Emulator evidence is in `phaseN/emulator/`.

**Status key.** Implemented · Partially Implemented · Deferred (needs backend or content) · Not Implemented.

## Functional requirements

| ID | Requirement (exact) | Current implementation | Source files | Test evidence | Status | Remaining work | Dependencies |
|---|---|---|---|---|---|---|---|
| FR16.1 | "The system shall display a library of short AI-animated Urdu story videos suitable for the child's level." Rule: videos produced in advance by the team and reviewed; no external or user-uploaded videos | Library screen and home preview from `assets/stories/library.json` (6 titles from Stitch), story and poem kinds, durations | `story_library.dart`, `story_video.dart`, `saved_stories_screen.dart`, `stories_home_screen.dart` | `stories_test.dart`; p6_01, p6_02 | Partially Implemented | Team-made videos; level metadata and filtering ("suitable for the child's level") | Content team; Module 8 (child level) |
| FR16.2 | "The system shall play a selected story video with play, pause and replay controls." Rule: videos stream over the internet; downloaded videos play offline | `video_player` with play/pause, replay at the end, seek bar, mute, fullscreen landscape; "coming soon" when there is no media | `story_player_screen.dart`, `video_player_panel.dart` | `stories_test.dart`; p6_03, p6_04 | Partially Implemented | Real media; streaming; downloads for offline play | Cloud Storage or backend |
| FR16.3 | "The system shall generate a short Urdu story using a large language model, the child's first name, a chosen theme and the child's known vocabulary." Rule: 60–150 words; only the first name is sent | `StoryGenerator` interface; `StoryRequest` carries childId, first name, options and (empty) allowed vocabulary; `BackendStoryGenerator` is pending and reports itself unavailable | `story_generator.dart`, `story_request.dart`, `create_story_screen.dart`, `generating_story_screen.dart` | phase 3 tests; p6_05 | Deferred | LLM backend; prompt; word-count rule | FastAPI and LLM backend; Module 4 vocabulary |
| FR17.1 | "The system shall check every word of a generated story against the child's allowed vocabulary list." Rule: at most 5% new words, highlighted and explained | Not implemented; no "Uses Words You Know" label is shown | — | — | Deferred | Validation pipeline; new-word highlighting | Backend; Module 4 |
| FR17.2 | "The system shall check each generated story with a child-safety filter and reject stories containing violence, fear, unsuitable themes or brand names." Rule: regenerate up to 3 times, then FR28.1 | Not implemented; no "Checked Safe" label is shown. The fallback path that a rejection leads to exists (`FallbackReason`) | `story_generator.dart` | phase 3 tests (fallback) | Deferred | Safety filter and retry loop | Backend |
| FR17.3 | "The system shall display the story text in Urdu Nastaliq script with word-by-word highlighting during narration." | Nastaliq, right to left, scene by scene; scene progress bar. **No word highlighting** | `story_reader_screen.dart`, `stories_parts.dart` (`UrduText`) | phase 3 tests; p6_07 | Partially Implemented | Word timing from the narration source and a highlighting renderer | Backend TTS word timings (device TTS progress is unreliable for Urdu and unverifiable without a voice) |
| FR17.4 | "The system shall narrate the story using Urdu text-to-speech." Rule: narration can be paused and replayed | `Narrator` interface; `TtsNarrator` uses device `flutter_tts` ur-PK; pause, replay and scene skip; reading timer when no Urdu voice is installed | `narrator.dart`, `story_reader_controller.dart` | phase 3 and phase 5 tests (including shared-TTS routing) | Partially Implemented | Real Urdu narration (MMS-TTS). **Urdu voice playback is not verified**: the emulator has no Urdu voice | Backend TTS |
| FR17.5 | "The system shall record stories watched or read and their quiz scores in the child's progress." | Stories created or read and every quiz attempt are saved per child on the device (SharedPreferences). Watched videos are not recorded; no link to Module 8 progress | `story_history.dart`, `generated_story.dart` | phase 4 and phase 5 tests; `phase5/emulator_attempts.txt`; Phase 6 read: 4 attempts on Sarah, none for Zara | Partially Implemented | Record watched videos; sync to cloud progress | Module 8; cloud persistence |
| FR18.1 | "The system shall generate 3 multiple-choice comprehension questions with picture or audio options from the story." Rule: exactly one correct answer that appears in the story | `StoryQuizSource` requested afresh on every attempt; validation (2–4 options, one correct); stored story has 3 team-written questions; **text options** plus a read-aloud question | `story_quiz_source.dart`, `story_quiz.dart`, `story_quiz_screen.dart` | phase 5 tests | Partially Implemented | AI-generated questions; picture or audio options | Backend LLM; images |
| FR18.2 | "The system shall score the child's answers and show the correct answers with audio." | First-try scoring; gentle retry until correct, so the right answer is reached and confirmed with praise and a chirp; stars on completion | `story_quiz_controller.dart`, `quiz_parts.dart` | phase 5 tests; p6_11–p6_13, p6_17 | Partially Implemented | Spoken correct answer (needs Urdu audio) | Backend TTS or recorded audio |
| FR28.1 | "The system shall serve a pre-validated stored story when generation fails validation 3 times, exceeds 20 seconds, or the internet is unavailable." | Unavailable backend and the 20 s timeout lead to the stored story, labelled "تیار کہانی" with a notice; never presented as AI | `story_generator.dart`, `stored_stories.dart`, `story_reader_screen.dart` | phase 3 tests (timeout, unavailable, cancel); p6_07 | Implemented (validation-failure trigger awaits the backend) | — | Backend for the validation trigger |

## Event–response table (Table 2.6)

| Event | SRS response | Current | Status |
|---|---|---|---|
| Personalised Story Requested | Build prompt, send to LLM, validate; no internet leads to stored stories | Request built; backend pending, so stored story | Deferred, with fallback Implemented |
| Generated Story Validated | Display text, start narration, generate questions; save to history | Display, narration and history saving work for the stored story | Partially Implemented |
| Comprehension Answers Submitted | Score; show correct answers with audio; award stars; save the score. **Exit before finishing: save a partial score marked incomplete** | Score, stars and saving work. An abandoned attempt saves **nothing** (approved Phase 5 behaviour) | Partially Implemented; **conflict C-2** |

## Non-functional and UI requirements

| ID | Requirement (summary) | Current | Status |
|---|---|---|---|
| PER-4 | 90% of stories ready within 15 s; otherwise FR28.1 after 20 s | 20 s timeout to fallback implemented; the 15 s target depends on the backend | Implemented (client side) |
| REL-3 | Story service failure recovers by retry or fallback without crashing or blocking | Fallback; Retry on the Generating and Quiz error states; tests cover failures | Implemented |
| USE-1 | Every child-facing instruction available as Urdu audio | Narration and question read-aloud only; headers, Create and dialogs are not spoken | Partially Implemented |
| USE-2 | Touch targets at least 48×48 dp | Buttons and tiles are at or above 48 dp (round buttons 56, options full width) | Implemented (by design review; tests check key controls) |
| USE-3 | Activity within 3 taps of home | Video: 2; Create and Generate: 3; My Stories: 3 | Implemented |
| USE-6 | Positive or neutral feedback only | No red crosses; no sound on a wrong pick; "دوبارہ کوشش کریں!" | Implemented |
| UI-1 | Large picture buttons, animations, Urdu audio, minimal text | Large tiles and cards, mascot animations; English sub-labels kept from Stitch | Partially Implemented (illustrations missing) |
| UI-2, CON-5 | Urdu right to left in Nastaliq | Noto Nastaliq Urdu, right to left, extra line height; no clipping at 5 sizes × 2 text scales | Implemented |
| UI-3 | Home button and Repeat Instruction button in fixed positions on every child screen | Back only (as in Stitch); speaker on Reader and Quiz | **Not Implemented; conflict C-5** |
| UI-4 | Stars and celebration for correct; gentle retry and the correct model for incorrect | Stars and dancing parrot; gentle retry | Implemented (the "correct model" shown by retry) |
| UI-6 | Phones and tablets 5–11" portrait; landscape for story videos | Fullscreen video is landscape and restores portrait; layouts checked by automated viewport tests at 320×568 to 800×1280 | Implemented (tablet verified by tests only; no physical tablet) |
| CON-7, SEC-6 | No ads, purchases or external links in the child area | None present | Implemented |
| FE-6 (§1.7.6) | Use the child's mastered words as the allowed vocabulary; questions on recently learned words | `allowedVocabulary` field present and empty | Deferred (Module 4 and backend) |

## Conflicts for Maryam's decision (unresolved; nothing was decided silently)

| # | Conflict | Sources | Current behaviour |
|---|---|---|---|
| C-1 | YouTube videos with at least 10 predefined questions, 3–4 picked at random, vs team-made AI videos with 3 generated questions | Scope §7.6 FE-1–FE-4 and LI-5 vs SRS FR16.1, FR18.1 (and the SRS change log, which says the module was moved to AI content) | Follows the SRS and the designs |
| C-2 | Save a partial score marked incomplete on exit vs save nothing | SRS Table 2.6 vs approved Phase 5 decision | Saves nothing |
| C-3 | Picture or audio answer options vs text options | FR18.1 vs `alif_story_quiz_1` | Text options plus a read-aloud question |
| C-4 | Show the correct answers with audio vs retry until correct | FR18.2 and UI-4 vs approved Phase 5 decision | Retry until correct, praise and chirp |
| C-5 | Home and Repeat buttons on every child screen; "Uses Words You Know" and "Checked Safe" labels on M17 vs Stitch designs without them | UI-3, M17 vs Stitch | Not shown (the labels must not appear before real validation exists) |
