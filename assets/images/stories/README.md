# Stories & Poems artwork (Module 6)

The Stitch exports load these images from private `lh3.googleusercontent.com/aida/...` URLs that need
a Google sign-in, so they could not be downloaded automatically. Export each image from Stitch and
save it here under the file name below. Until a file exists, the app shows a neutral placeholder tile.

| File | Stitch image (alt text) | Used for |
|---|---|---|
| `clever_parrot.jpg` | چالاک طوطا / طوطے کا پیلا سفر | Saved story thumbnail, Parrot character tile |
| `little_star.jpg` | ننھا ستارہ | Saved story thumbnail |
| `rabbit_apple.jpg` | خرگوش اور سیب | Saved story thumbnail, Rabbit character tile |
| `rain_song.jpg` | بارش کا گیت | Saved story thumbnail |
| `bear.jpg` | بھالو اور شہد / بھالو اور چاند | Saved story thumbnail, Bear character tile |
| `fox.jpg` | چُست لومڑی / لومڑی اور باغ | Saved story thumbnail, Fox character tile |
| `parrot_flight.jpg` | طوطے کی اُڑان | AI story artwork |

The parrot mascot in headers, the Generating screen and the Story Completed pop-up reuses Module 1's
`assets/images/mascot/` images.

The stored fallback story (`assets/stories/stored_stories.json`) uses, unchanged, the four images the
Stitch reader design originally referenced (its `data-stitch-original-script`), which already ship with
Module 1: `modules/card_stories.jpg`, `avatars/parrot_happy.jpg`, `avatars/parrot_love.jpg` and
`avatars/parrot_excited.jpg`. The Create AI Story character tiles use the four character files above.
