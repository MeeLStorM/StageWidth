# StageWidth 1.0.3

StageWidth 1.0.3 used **85% less CPU at idle** in our single-Mac test. It checks window details less often when the desktop is still and keeps the 16 ms checks during Mission Control transitions.

**[Download StageWidth 1.0.3 for macOS](https://github.com/MeeLStorM/StageWidth/releases/download/v1.0.3/StageWidth-1.0.3-universal.zip)** · [SHA-256 checksum](https://github.com/MeeLStorM/StageWidth/releases/download/v1.0.3/StageWidth-1.0.3-universal.zip.sha256) · [Русская инструкция](https://github.com/MeeLStorM/StageWidth/blob/v1.0.3/README.ru.md)

### Performance compared with 1.0.2

| Measurement | 1.0.2 | 1.0.3 |
| --- | ---: | ---: |
| Average CPU at idle (25 s) | 1.47% | 0.23% |
| Average CPU with a full-width window at rest (18 s) | 1.83% | 0.33% |
| Average CPU during Mission Control switches (13 s) | 3.12% | 2.12% |
| Memory footprint at the end of the idle test | 12.78 MiB | 12.56 MiB |
| Time from focus to full width | 40–47 ms | 37–43 ms |

We tested both versions on one Apple silicon Mac running macOS 27.2.1 with one display and Stage Manager’s recent apps strip visible. CPU figures cover the StageWidth process alone, with 100% equal to one CPU core. The 85% reduction uses the unrounded measurements. Results may vary on other setups.

Each version completed three Mission Control round trips between two test windows. On every return, the window regained its full width in one size change. We observed no repeated resizing. In a separate Safari check, a window narrowed by hand kept its chosen width.

### Install or update

The universal ZIP supports Apple silicon and Intel Macs running macOS 15 or later. [Verify the download](https://github.com/MeeLStorM/StageWidth/blob/v1.0.3/docs/signing.md#verify-a-download), quit the previous version, then unzip and replace StageWidth in Applications.

This preview uses the same self-signed certificate as 1.0.2. Apple has not notarized it. See the [first-launch instructions](https://github.com/MeeLStorM/StageWidth/blob/v1.0.3/README.md#install) for macOS warnings and Accessibility access. Native full-screen windows remain excluded.

# StageWidth 1.0.2

First public preview for macOS 15 and later. The ZIP contains Apple silicon and Intel slices.

- Restores full width after switching to a different app and back through Mission Control with Stage Manager recent apps enabled.
- Keeps a manually narrowed window at its chosen width. Native full-screen windows are excluded.
- Includes a menu bar command to expand the active window, pause and optional launch at login.
- Includes English and Russian menus.

**First launch** — The universal build is self-signed and has no Apple notarization. See the [installation guide](README.md#install) before opening it. Accessibility access is required. The preview has no automatic updater.

**Test coverage** — Window behavior checked in Safari on one Apple silicon Mac. Please report your macOS version, display layout and reproduction steps for other configurations.
