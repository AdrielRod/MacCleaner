# Vemos Cleaner

The macOS cleaner that doesn't trust itself.

Every file it wants to delete is listed individually with size, path, and a note when something needs a second look. Before you confirm, you can export the full kill-list as Markdown — and paste it into an LLM (or read it yourself) to catch anything the scanner shouldn't have picked.

Built for devs. Targets the places where dev disk actually disappears.

## What it cleans

| Scanner | Hits | Reversibility |
|---|---|---|
| Xcode DerivedData | per-project + shared `.noindex` (flagged) | Trash |
| Xcode Device Support | iOS/watchOS/tvOS/macOS/visionOS symbols | Trash |
| iOS Simulators | runtimes marked unavailable | Permanent (`simctl delete`) |
| Stale `node_modules` | projects untouched 30+ days, in folders you opt in to | Trash |
| Docker | `docker system prune` reclaimable | Permanent |
| Homebrew | old versions + download cache | Permanent |
| Application Caches | `~/Library/Caches`, Apple system caches filtered out | Trash |
| Logs | `~/Library/Logs`, ≥1 MB | Trash |

## Design choices worth noting

**Item-level review.** No "Smart Scan, click Clean, trust me." Every item has its own checkbox.

**Export before cleaning.** One button copies (or saves) the entire selection as Markdown. Paste it into Claude/ChatGPT and ask: "did anything here look wrong?" Scanner ID, reversibility flag, and per-item notes all travel with the export.

**No surprise TCC prompts.** Other cleaners crawl `~` and trigger separate macOS permission prompts for `~/Documents`, `~/Desktop`, `~/Downloads`. Vemos doesn't crawl. You point it at your projects folder once via `NSOpenPanel`. The folder picker *is* the consent — macOS doesn't escalate after.

**Apple system caches stay out.** `com.apple.*` and friends are managed by macOS. They're noise in a dev-focused tool. Filtered.

**`Unsaved_Xcode_Document-*` left alone.** Those DerivedData folders hold Xcode scratch buffers you never saved. Skipped by default.

**Active-app awareness for `.ShipIt` updaters.** `com.microsoft.VSCode.ShipIt` (the auto-updater stage directory) is filtered if VS Code is running, surfaced with a warning when it isn't.

**Trash by default.** Anything reversible goes to the system Trash. Permanent operations (`brew cleanup`, `docker prune`, `simctl delete`) get an orange badge in the confirm modal.

## Stack

- macOS 15+, Swift 6, SwiftUI
- AppKit for `NSOpenPanel`, `NSWorkspace`, `NSPasteboard`
- Zero external dependencies
- No sandbox (required to run `brew`, `docker`, read `~/Library/Developer`, walk opt-in dev folders)
- No telemetry, no network, no analytics, no auto-update

## Build

```bash
xcodebuild -project MacCleaner/MacCleaner.xcodeproj \
  -scheme MacCleaner -configuration Debug -destination 'platform=macOS' \
  build CODE_SIGNING_ALLOWED=NO
```

Or open `MacCleaner/MacCleaner.xcodeproj` in Xcode 16+ and run.

## Architecture

`Scanner` protocol — every cleaner implements `scan() -> ScanResult` and `clean([ScanItem])`. Default reversibility is trash; override to `false` for shell-out cleanup.

`ScannerListViewModel` registers a fixed list of scanners, runs them in parallel via `TaskGroup`, and bridges per-`ScannerEntry` `ObservableObject` changes back to its own publisher so the overview stays reactive without coupling.

`DevRootsStore` is the single source of truth for which folders the `node_modules` scanner is allowed to walk. Persisted in `UserDefaults`. The `NSOpenPanel` is the only entry point — the user always knows which folders the app sees.

Design tokens in `Theme.swift`. Source of truth: `MacCleaner/DESIGN.md`.

## Status

Personal tool, open-sourced. Not on the App Store, not actively distributed, no paid version planned.

If you want a Mac cleaner with more breadth (system-wide junk, duplicate finder, fat-binary thinning), use CleanMyMac. Vemos isn't trying to be that.

## License

MIT.
