# Module 6 — Missing asset inventory (Phase 6)

Checked on 2026-12-11. All of the assets below are **still missing**.

**Why they are missing.** The Stitch exports load every illustration from private `lh3.googleusercontent.com/aida/...` URLs that need a Google sign-in, so none could be downloaded. Nothing was downloaded from other websites, and no substitute illustrations were generated.

**Current fallbacks.** Until a file exists, the app shows a neutral placeholder tile (or reuses Module 1's mascot images). These are **not** final assets.

## Illustrations (`assets/images/stories/`, already declared in `pubspec.yaml`)

| Expected file | Design reference (Stitch alt text) | Screens that use it | Current fallback | Recommended size and format | Needed for final visual match? |
|---|---|---|---|---|---|
| `clever_parrot.jpg` | چالاک طوطا / طوطے کا پیلا سفر | Saved Stories card, Stories home preview, Player list row, Create: Parrot tile | Placeholder tile (book icon) | 800×600 (4:3) JPG; the subject centred so the circular character-tile crop works | Yes |
| `little_star.jpg` | ننھا ستارہ | Saved Stories card, home preview, Player row | Placeholder | 800×600 JPG | Yes |
| `rabbit_apple.jpg` | خرگوش اور سیب | Saved Stories card, Player row, Create: Rabbit tile | Placeholder | 800×600 JPG, subject centred | Yes |
| `rain_song.jpg` | بارش کا گیت | Saved Stories card, Player row | Placeholder | 800×600 JPG | Yes |
| `bear.jpg` | بھالو اور شہد / بھالو اور چاند | Saved Stories card, Player row, Create: Bear tile | Placeholder | 800×600 JPG, subject centred | Yes |
| `fox.jpg` | چُست لومڑی / لومڑی اور باغ | Saved Stories card, Player row, Create: Fox tile | Placeholder | 800×600 JPG, subject centred | Yes |
| `parrot_flight.jpg` | طوطے کی اُڑان | Stitch's AI Stories Bank and history examples | Not referenced by the code yet (AI stories have no artwork until the backend exists) | 800×600 JPG | Only for AI story artwork |
| Dancing parrot (`alif_story_quiz_2`, alt "الف طوطا خوشی سے ناچ رہا ہے") | Test Completed pop-up | Quiz completion dialog | Module 1's `mascot/` excited parrot with a gentle dance animation | 512×512 PNG with a transparent background | Desirable; the current fallback is on-brand |
| Generating-screen parrot (`alif_generating_story`) | Generating screen | Generating | Module 1's excited mascot | 512×512 PNG, transparent | Optional |

The catalog (`assets/stories/library.json`) already names the six thumbnail files, so adding the files needs no code change.

## Story videos (`assets/stories/videos/`)

| Catalog id | Title | Length (catalog) | File | Status |
|---|---|---|---|---|
| `chalak-tota` | چالاک طوطا | 3:00 | `video: null` | Missing |
| `nanha-sitara` | ننھا ستارہ (poem) | 2:00 | `video: null` | Missing |
| `khargosh-aur-seb` | خرگوش اور سیب | 4:00 | `video: null` | Missing |
| `barish-ka-geet` | بارش کا گیت (poem) | 2:00 | `video: null` | Missing |
| `bhalu-aur-shehad` | بھالو اور شہد | 3:00 | `video: null` | Missing |
| `chust-lomri` | چُست لومڑی | 3:00 | `video: null` | Missing |

**Current fallback.** The player shows "یہ ویڈیو جلد آ رہی ہے" (honest "coming soon"). No fake playback.

**Recommended format.** MP4 (H.264 video, AAC audio), 16:9, 1280×720, made and reviewed by the team as FR16.1 requires (no YouTube or user uploads). Put each file in `assets/stories/videos/` and set `"video": "assets/stories/videos/<id>.mp4"` in `library.json`.

**App size.** Bundling six 2–4 minute videos would add tens of MB to the APK. FR16.2 describes streaming with downloads for offline use, which is deferred backend work (see BACKEND_READINESS.md).

## Present and in use (for completeness)

- **Mascot images:** Module 1's `assets/images/mascot/` (headers, dialogs, Generating), used unchanged.
- **Stored fallback story scenes:** `assets/images/modules/card_stories.jpg`, `avatars/parrot_happy.jpg`, `parrot_love.jpg` and `parrot_excited.jpg`. These are Module 1 files that the Stitch reader originally referenced, used unchanged.
- **Data files:** `assets/stories/library.json` and `assets/stories/stored_stories.json` (team-written FR28.1 story; two wrong-answer options corrected in Phase 6, C4).
