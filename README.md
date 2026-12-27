# Showcard 2.0

Showcard is a dark, cross-platform creative media-card studio for movies, series, music, and games.

## Features

- **Multi-Media Discovery:** Search movies and series (TMDB), music (iTunes, Deezer), and games (IGDB).
- **Recent Scrobble Import:** Fetch recent listens from public ListenBrainz and Last.fm profiles.
- **Link Import:** Paste links from Spotify, Apple Music, Deezer, YouTube, YouTube Music, SoundCloud, TMDB, IGDB.
- **17 Built-in Templates:** Layouts across Music, Movies & Series, Games, and Universal.
- **Creative Engine Editor:** Live preview with controls for content, ratio, appearance, typography, layout, roundness, and free layers (text, image, shape).
- **Cover Palette:** Automatically extracts dominant colors from cover art for backgrounds and accents.
- **Music Preview & Lyrics:** Plays 30-second previews (Deezer / iTunes) with SoLoud FFT visualizer support and online lyrics lookup via LRCLIB.
- **High-Res Export:** Export cards as PNG/JPG (2160 px wide) or MP4 (1080 px H.264 with optional audio).
- **Local Projects:** Save, organize, duplicate, and edit drafts locally.

## Tech Stack

- **Framework:** Flutter
- **Database:** Drift (local JSON project storage)
- **Audio & Visualizer:** SoLoud
- **Design System:** Dark-only UI with responsive navigation

## Setup & Build

1. Clone the repository.
2. Keep `.env.example` as the safe bundled default. For API access, pass keys
   via `--dart-define`:
   - `TMDB_API_KEY`
   - `IGDB_CLIENT_ID`, `IGDB_CLIENT_SECRET`
   - `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET` (for resolving pasted Spotify links)
4. Run the app:
   ```sh
   flutter pub get
   flutter pub run build_runner build --delete-conflicting-outputs
   flutter run
   ```

*iTunes, Deezer, ListenBrainz, Last.fm, and oEmbed link imports work without API keys.*

## License

Showcard is licensed under the GNU General Public License v3.0. See
`LICENSE`.
