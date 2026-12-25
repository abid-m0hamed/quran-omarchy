# Quran Audio Player

An Omarchy bar widget for streaming and downloading Quran recitations. Browse or search by reciter, surah, or favorites; control playback with keyboard shortcuts, repeat modes, and autoplay; and track listening with a 7-day history and top surahs and reciters. Restores playback state and favorites, follows audio output changes, supports custom storage, and offers offline single or bulk downloads with progress, error reporting, disk-space safeguards, and safe deletion of managed files.

![Desktop Screenshot](preview.png)
![Bar Widget](screenshots/homepage.png)
![Analytics Page](screenshots/analytics.png)
![Settings Page](screenshots/settings.png)


## Features

- **Offline Playback & Storage Management**: Download surahs locally with pre-download HTTP `HEAD` size inspection, delete cached files directly from the library, and configure a custom storage directory (default: `~/Music/Quran/{reciter_name}`). Changing the directory triggers an automatic rescan so missing or incomplete files are accurately flagged.
- **Dynamic Audio Output Routing**: Tracks the system default audio output device in real time, seamlessly adapting to output changes (e.g., speakers to headphones) and shell restarts without overlapping playback.
- **Favorites & Reciter Availability Handling**: Bookmark surah/reciter pairs for quick access, filter across surahs, reciters, and favorites, and handle partial-catalog reciters with availability indicators and scope-accurate highlighting.
- **Quick Quran.com Links**: Open the current surah on Quran.com with **Read** or its Ibn Kathir tafsir with **Tafsir**.
- **Playback Persistence**: Automatically saves and restores the active reciter, surah, playback position, repeat mode (`none`, `once`, `multiple`), favorites, and download path across sessions.
- **Listening Analytics**: Tracks cumulative listening time, a 7-day daily history chart, and top 5 surahs and reciters.
- **Keyboard Navigation**: Full keyboard control for playback, repeat cycling, browsing, search, favorites, analytics, and settings.

## Dependencies

- `omarchy-shell` (Omarchy 4.5 / 4.6+)
- `qt6-multimedia` (`QtMultimedia` QML module)
- `curl` (HTTP `HEAD` size checks and downloads)
- `find` and `rm` (local `.mp3` indexing and deletion)

## Installation

1. Copy or clone this repository to `~/.config/omarchy/plugins/io.github.abid-m0hamed.quran-omarchy/`.
2. Rescan plugins and add the widget to your bar:

```bash
omarchy-shell shell rescanPlugins
omarchy bar put io.github.abid-m0hamed.quran-omarchy --section right
```

## Usage

- **Bar widget**: Left-click to toggle the popup; right-click to play/stop directly.
- **Player**: Use the enlarged media controls for shuffle, previous, play/stop, next, and repeat; the play/stop button uses inverted high-contrast colors. **Read** and **Tafsir** open the current surah on Quran.com.
- **Library**: Expand **Browse** to switch between **Surah**, **Reciter**, and **Favorites**, search, star items, download for offline use, or remove local files. Press `Esc` or click outside the search field to clear its focus.
- **Settings**: Update the download directory directly in the input field. An inline save button appears when the path differs from the stored location; saving or pressing `Enter` immediately re-scans the directory.

## Keybindings

| Key | Action |
| --- | --- |
| `Space` | Play / Stop |
| `←` / `→` | Seek -15s / +15s |
| `p` / `n` | Previous / Next surah |
| `r` | Cycle repeat mode |
| `b` | Toggle Browse |
| `f` | Toggle favorite |
| `a` | Analytics |
| `s` | Settings |
| `/` | Focus search |
| `Esc` | Clear search focus, Back, or Close |

## Offline Downloads

- Download individual surahs or bulk download all missing surahs for a reciter.
- Delete individual downloaded surahs or remove all downloaded surahs for a reciter once all available surahs are downloaded.
- All download, delete, and status notifications use confirmation/status modal overlays instead of inline text.

## Removal

```bash
omarchy bar remove io.github.abid-m0hamed.quran-omarchy
rm -rf ~/.config/omarchy/plugins/io.github.abid-m0hamed.quran-omarchy
omarchy-shell shell rescanPlugins
```

## Credits

- Audio recitations API provided by [way2quran.com](https://way2quran.com/).

## License

This project is licensed under the MIT License. See the [License](LICENSE) file for details.
