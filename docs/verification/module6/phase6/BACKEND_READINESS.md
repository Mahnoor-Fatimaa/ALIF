# Module 6 — Backend readiness (Phase 6)

No backend was implemented in Phase 6, and there are no API keys, paid services, network calls or new AI models. This document lists what exists, so the backend can later be connected **without replacing screens or navigation**.

All services are reached through `StoriesServices` (`lib/services/stories/stories_scope.dart`), which `main.dart` builds once and `StoriesScope` provides to the screens. Connecting a backend means building `StoriesServices` with different implementations; the screens stay unchanged.

## Existing integration points

| Area | Interface or type | Current implementation | Backend implementation to add | Screens affected |
|---|---|---|---|---|
| Story generation | `StoryGenerator.generate(StoryRequest) → StoryDraft` | `BackendStoryGenerator`: **pending**, throws `StoryServiceUnavailable` | HTTP client to the FastAPI story endpoint | None |
| Request options | `StoryRequest` (childId, childName, `StoryOptions` character, colour and theme, `allowedVocabulary`) | Built on Create from the selected child; vocabulary is empty | Fill `allowedVocabulary` from Module 4 mastered words (FE-6). Send only the first name (FR16.3 rule) | None |
| Validation | `StoryContentValidator` | `StructuralStoryValidator` (structure only; no vocabulary or safety claims) | Server-side vocabulary (≤5% new words) and safety filter, with regeneration up to 3 times (FR17.1–17.2) | Reader could show "Uses Words You Know" and "Checked Safe" **only once these exist** |
| Orchestration | `StoryGenerationService.create()` | 20 s timeout, cancellation token, FR28.1 fallback, saves to history | Unchanged; add the "failed validation 3×" reason when the backend reports it | None |
| Stored fallback | `StoredStoryCatalog` (`fallbackFor`, `byId`) | `AssetStoredStoryCatalog` from `assets/stories/stored_stories.json` (1 story) | More team-written stories, possibly matched to the request's options | None |
| Generated story model | `GeneratedStory` (`source` ai or storedFallback, `fallbackReason`, scenes with text and optional image, options, timestamps, bookmark, `quizAttempts`) | Saved as JSON | Add scene image URLs and word timings (see below) | Reader shows images when present |
| Illustrations | `StoryScene.image` | Asset paths for the stored story; none for AI | URLs from the backend, cached locally | Reader, history and bank cards |
| Narration | `Narrator` (`prepare`, `speak` with `onProgress`, `stop`, `dispose`) | `TtsNarrator` (device TTS ur-PK; shared-channel routing fix) with a reading-timer fallback; `SilentNarrator` | `AudioNarrator` that plays backend MMS-TTS audio per scene | None |
| Word highlighting (FR17.3) | Not present | — | Word timing data per scene (start and end per word) and a highlighting text widget in the Reader | Reader text card (new rendering inside the existing card) |
| Quiz questions | `StoryQuizSource.questionsFor(story)`, `sourceFor(story)`, checked by `validateQuizQuestions` | Stored questions for stored stories; `BackendStoryQuizSource` **pending** for AI stories (shows "not ready" with Retry) | Fresh AI questions **on every attempt** (already requested per attempt); picture or audio options would need `QuizQuestion` option media fields | Quiz option widget (if picture options are adopted) |
| Story history | `StoryHistory` (ChangeNotifier) | On device, SharedPreferences key `storyHistory_{childId}`; whole-list writes; failed writes roll back only their own entry | Pull out an interface (e.g. `StoryHistoryRepository`) with a cloud implementation (`users/{uid}/children/{childId}/stories`) | None (screens use the same methods) |
| Bookmarks, likes, saves | `StoryFlags` (ChangeNotifier) | SharedPreferences, per child | Same interface pull-out and cloud sync | None |
| Video library | `StoryLibrary.loadAll()`, `StoryVideo` (`videoAsset`, `thumbnail`, `isPlayable`) | `AssetStoryLibrary` from `assets/stories/library.json` | Remote catalog with stream URLs, downloads for offline use and level metadata (FR16.1–16.2) | Player panel: add a network source next to the asset source |
| Quiz attempt persistence | `QuizAttempt` (takenAt, totalQuestions, correctFirstTry, questionSource), `StoryHistory.addQuizAttempt` | Appended once per finished quiz (controller-level duplicate protection) | **Add a unique `attemptId`** generated on the device, and make the backend write idempotent (upsert by attemptId) so retries never duplicate | None |
| Progress and rewards | — | Scores live on each story only; nothing is added to `ChildProfile.stars` | Module 8: report watched videos, read stories and quiz scores (FR17.5) to the progress service | Module 8 |

## Persistence limitations (unchanged since Phase 5)

- SharedPreferences has no transactions. Each child's list is rewritten whole. Concurrent writes are serialised in memory, and a failed write removes only its own entry.
- There is no database-level idempotency. Duplicate protection sits in the quiz controller: one finished quiz hands out one attempt.
- Nothing is synced to the cloud.

## Not done in Phase 6 (by instruction)

Real AI stories, safety and vocabulary validation, illustrations, backend narration, word highlighting, AI quiz generation, cloud history, attempt ids, streaming and download for offline use, and Module 8 integration all remain separate work.
