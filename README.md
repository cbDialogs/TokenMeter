<p align="center"><img src="docs/icon.png" width="128" alt="TokenMeter icon"></p>

# TokenMeter

A small native macOS app that shows your Claude Code usage as an analog speedometer, so you can tell at a glance whether you're ahead of or behind pace for the week.

<p align="center"><img src="docs/screenshot.png" width="240" alt="TokenMeter: three gauges, one over the other, for Fable weekly, all-models weekly and session usage"></p>

## What it shows

| Element | Meaning |
|---|---|
| **Top gauge** | Actual Fable weekly usage, from Anthropic |
| **Middle gauge** | Actual weekly usage across all models (the limit Opus and Sonnet count against) |
| **Bottom gauge** | Current 5-hour session usage and when it resets |
| **Blue needle** and big number | The actual usage for that gauge |
| **Blue triangle marker** and dashed line | Where you *should* be based on the work week, the same on both weekly gauges |
| **Colored arc** | Green up to pace, amber up to 10 points over, red beyond that. The session gauge has no pace: green to 70%, amber to 90%, red beyond |
| **Status line** | The time of the last update, or what went wrong |

### On the desktop

The meter sits on the desktop, under every other window and on every Space, with a transparent background, and clicks pass straight through it.

**Settings ▸ Position** (⌘,) places it: pick a corner of the main display, the distance from each edge, and a size. To place it by hand, choose **Move Meter…** there or **File ▸ Move Meter** (**⇧⌘M**): it floats on top with a dashed outline, and you can drag it and resize it from the edges. Choose **Done Moving** to put it back on the desktop; the settings update to match.

### Expected pace

Only work hours count: Monday–Friday, 8:00 AM–5:00 PM local time, 45 hours in all. The week starts on the day your weekly limit resets, which you set in **Settings ▸ Pace ▸ Reset day of week** (Sunday by default).

With a Sunday reset:

- Monday 8:00 AM → 0%
- Wednesday 12:30 PM → 50%
- Friday 5:00 PM → 100%

With a Wednesday reset the same 45 hours run Wednesday, Thursday, Friday, Monday, Tuesday: 60% by Friday evening, 100% by Tuesday 5:00 PM.

Pace doesn't move overnight or over the weekend, and it drops back to 0% at midnight on the reset day. To change the hours or workdays, edit `workdayStartHour`, `workdayEndHour` and `workdays` in `Sources/TokenMeter/PaceCalculator.swift`.

> The reset day is a setting, not read from Anthropic. The actual reset time is shown on each dial as "resets …"; pick the day that matches it.

## Where the data comes from

TokenMeter reuses the login that Claude Code already stores:

1. It reads Claude Code's OAuth token from the macOS Keychain (item `Claude Code-credentials`) using `/usr/bin/security`.
2. It calls `GET https://api.anthropic.com/api/oauth/usage`, the same endpoint behind `/usage` in Claude Code.
3. It polls every 2 minutes. Press **⌘R** to refresh now.

The token is only sent to `api.anthropic.com`. TokenMeter **never refreshes the token itself**, because that would rotate Claude Code's refresh token and could break Claude Code's login. Claude Code's login lasts about 8 hours without use. When it expires, the needles dim and the meter says *"Stale since 5:12 PM — open any `claude` session to refresh"*. Start Claude Code and the meter recovers on its next poll.

### Keeping the login fresh (optional)

**TokenMeter → Settings… (⌘,) → Keep Claude Code login fresh.** Off by default.

When it's on, TokenMeter runs a tiny prompt shortly before the token expires (or right after a 401), so Claude Code renews its own login and the meter never goes stale:

```sh
claude -p --no-session-persistence --tools "" --model haiku "Reply with the single word OK."
```

It runs in a temporary directory, at most once every 10 minutes, and is killed after 90 seconds. Each run costs a small amount of Haiku usage. `claude` is looked up in `~/.local/bin`, `~/.claude/local`, `~/.npm-global/bin`, Homebrew and `/usr/local/bin`, then via your login shell. If the run fails, the status line says why and the failure is recorded in `~/Library/Logs/TokenMeter.log`.

If Anthropic rate-limits the endpoint, TokenMeter waits as long as the server asks (up to 30 minutes) before trying again. Failed requests are recorded in `~/Library/Logs/TokenMeter.log`, without the token.

> Long-lived tokens from `claude setup-token` don't work here: they lack the `user:profile` scope the usage endpoint requires.

This endpoint isn't a documented public API and may change. Missing values show as `--` and don't crash the app.

## Requirements

- macOS 15 or later
- Claude Code installed and logged in with a Claude subscription
- To build: Xcode or the Swift 6 toolchain

## Install

Download **TokenMeter.dmg** from the [latest release](../../releases/latest) or directly from [`dist/TokenMeter.dmg`](dist/TokenMeter.dmg?raw=1), open it, and drag **TokenMeter** into **Applications**.

The app is signed with a Developer ID and notarized by Apple, so it opens without Gatekeeper warnings. It's a universal build (Apple silicon and Intel).

## Build from source

```sh
swift test                 # run the unit tests
swift run                  # run in development
./scripts/build-app.sh     # → build/TokenMeter.app
./scripts/make-dmg.sh      # → build/TokenMeter.dmg (ad-hoc signed)
./scripts/notarize.sh      # → signed, notarized, stapled DMG, copied to dist/
swift scripts/make-icon.swift   # regenerate Resources/AppIcon.icns
```

`notarize.sh` needs a Developer ID Application certificate and a saved `notarytool` profile. Set `SIGN_IDENTITY` and `NOTARY_PROFILE` to use your own.

`open Package.swift` opens the project in Xcode.

## Project layout

```
Sources/TokenMeter/
  TokenMeterApp.swift    menu commands, Settings scene
  MeterWindowController.swift  desktop-level window, move mode
  ContentView.swift      three gauges and status line
  GaugeView.swift        Canvas-drawn speedometer
  SettingsView.swift     Settings window (position, reset day, keep-login-fresh)
  UsageService.swift     Keychain read, polling, error state
  LoginRefresher.swift   optional `claude -p` run that renews the login
  UsageModels.swift      lenient decoding of the usage response
  PaceCalculator.swift   work-hours pace math
Tests/TokenMeterTests/   pace and decoding tests
Resources/                Info.plist, AppIcon.icns
dist/                    notarized TokenMeter.dmg
scripts/                 icon, .app, .dmg and notarization scripts
```
