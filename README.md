# RAM

A minimal, local-first diary app for macOS.

Your entries are plain markdown files on your filesystem — no accounts, no servers, no lock-in.

## Features

- **Local-first** — works fully offline, no login required
- **Plain markdown storage** — each entry is a `.md` file you can open with any editor
- **Inline markdown rendering** — Notion-style rich text editing (headings, bold, italic, lists, quotes)
- **Autosave** — saves automatically as you type (~700ms debounce)
- **Full-text search** — search across all entries offline
- **Multiple entries per day** — no limit on daily entries
- **External sync** — place your diary folder in iCloud Drive, Google Drive, Dropbox, or any synced folder
- **Persistent folder access** — remembers your chosen folder across app restarts (macOS security-scoped bookmarks)
- **Conflict detection** — warns when sync conflict files are detected

## File Structure

```
/YourDiaryFolder/
  /2026/
    2026-05-28_091530.md
    2026-05-28_213045.md
    2026-05-27_180000.md
```

Each file is named `YYYY-MM-DD_HHmmss.md` and contains standard markdown.

## Getting Started

### Prerequisites

- macOS 12+
- Flutter 3.40+ (for building from source)
- Xcode (with command line tools)

### Build & Install

```bash
flutter pub get
flutter build macos --release
cp -R build/macos/Build/Products/Release/ram.app /Applications/RAM.app
```

### Development

```bash
flutter pub get
flutter run -d macos
```

## Architecture

| Layer | Description |
|-------|-------------|
| `lib/models/` | Data models (`DiaryEntry`) |
| `lib/services/` | File I/O, markdown conversion, bookmark persistence |
| `lib/screens/` | Home (list + search) and Editor screens |

**Key design decisions:**

- No database — reads/writes `.md` files directly
- No backend — sync is delegated to external services (iCloud, Google Drive, etc.)
- Flutter Quill for rich text editing with custom markdown-to-delta conversion
- macOS security-scoped bookmarks for persistent folder access

## Philosophy

RAM should still be usable even if development stops permanently. All diary data is stored as plain markdown files that can be read by any text editor, on any operating system, forever.

## License

MIT
