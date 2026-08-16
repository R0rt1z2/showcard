# ShowCard Android

ShowCard is a native Android application designed to create beautiful, shareable cards for your favorite media: movies, music, and games. It provides a sleek, glassmorphic UI and deep integration with popular media APIs.

## Support

For any questions/suggestions, you can head over to the dedicated [Telegram Channel](https://t.me/showcarrd)

## Features

- **Multi-Media Search**: Search for movies (TMDB), music (iTunes/Apple Music/Spotify), and games (IGDB).
- **Recent Scrobble Import**: Fetch what you're currently listening to via Last.fm or ListenBrainz.
- **Glassmorphic Design**: Stunning card previews with real-time blur and customizable aesthetics.
- **Dynamic Theming**: Material You support for a personalized experience.
- **Card Editor**: Fine-tune your card's appearance, including typography, colors, and layout.
- **Haze Integration**: Advanced glass effects using the Haze library.

## Tech Stack

- **Language**: Kotlin
- **UI Framework**: Jetpack Compose
- **Architecture**: MVVM with StateFlow
- **Networking**: Retrofit + OKHttp
- **Image Loading**: Coil
- **Blur Effects**: Haze, Blurry
- **Theming**: Material 3 + Palette (for dynamic colors)
- **Local Storage**: DataStore Preferences

## Setup & Build

1. Clone the repository.
2. Copy `local.properties.example` to `local.properties`.
3. Fill in your API keys in `local.properties`:
   - [TMDB API Key](https://www.themoviedb.org/documentation/api)
   - [IGDB API Key](https://api-docs.igdb.com)
   - [Last.fm API Key](https://www.last.fm/api)
   - [Spotify Client ID/Secret](https://developer.spotify.com/documentation/web-api) (Optional)
4. Build the project using Android Studio or `./gradlew assembleDebug`.

## Web Service

- Use the browser version at [showcard-web.vercel.app](https://showcard-web.vercel.app/) to create and share cards online.

## License

This project is licensed under the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details.
