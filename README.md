<img src="docs/icon.svg" width="92" align="right" alt="StageWidth icon">

# StageWidth

**Keep full-width windows when switching apps in Mission Control.** A small macOS menu bar utility for people who use Stage Manager with recent apps enabled.

**[Download for macOS](https://github.com/MeeLStorM/StageWidth/releases)** · [Русский](README.ru.md) · [Install](#install) · [How updates work](docs/signing.md) · [MIT license](LICENSE)

![Illustration of the same window switch with and without StageWidth](docs/demo.gif)

When you leave a full-width window in Mission Control, macOS can shrink it to make room for the recent apps strip. StageWidth remembers the window's width for this session and restores it when you return. Drag an edge to make the window smaller and it keeps your new width. The strip stays enabled and may be covered by the window.

## Install

1. Download the **universal ZIP** and the matching `.sha256` file from **Releases**. The automatically generated source archives contain code for developers.
2. [Verify the download](docs/signing.md#verify-a-download), unzip it and move **StageWidth.app** to Applications. Quit any other copy first.
3. **This build is self-signed and has no Apple notarization.** macOS may block the first launch. If you have verified and trust this copy, follow [Apple's instructions](https://support.apple.com/en-us/102445) for opening an app from an unidentified developer. Keep Gatekeeper enabled. Never install a certificate or trust profile for this app. If macOS reports malware or a damaged app, stop.
4. Turn on Stage Manager and its recent apps strip in **System Settings → Desktop & Dock**. Open StageWidth and grant it access under **Privacy & Security → Accessibility**. This is a powerful permission. Review the [source](Sources) before granting it.
5. Look for the double arrow in the menu bar. **Launch at Login** is optional and off by default.

## Try it

In Safari, use **Expand Current Window to Full Width** in the StageWidth menu. Open Mission Control, select another app, open Mission Control again and choose Safari. Repeat after manually narrowing Safari. Only the first window size should be restored to full width.

StageWidth works with ordinary resizable windows. It skips native full-screen, minimized and modal windows. It does not choose which app receives focus. It waits for the selected window to become active before resizing it. Pause or quit from the menu.

## Compatibility and privacy

- macOS 15+ deployment target. Universal build for Apple silicon and Intel. The window logic was tested in Safari on one Apple silicon Mac with macOS 27.2.1. Other macOS versions, Intel hardware and multiple physical displays still need testing.
- Mission Control detection uses window geometry and timing. A brief resize may be visible. Custom windows, different display layouts and other window managers may affect the result. Windows already narrow at launch stay narrow until you expand them.
- StageWidth reads window attributes and on-screen window metadata locally. It checks mouse button and drag timing. It does not capture screenshots, read document text, record keystrokes, write activity logs or send data over the network. The app has no analytics or automatic updater.
- To uninstall, disable Launch at Login, quit, remove StageWidth from Accessibility, then move the app to the Trash.

## Build locally

Install Xcode or the Command Line Tools with a macOS 15 or newer SDK. Run `make test all`. Open `build/local/StageWidth.app`. Local builds have a separate identifier and an ad hoc signature. Rebuilding can require a new Accessibility grant. No release key is needed.

[Release procedure](docs/signing.md) · [What changed](CHANGELOG.md) · [Report a problem](https://github.com/MeeLStorM/StageWidth/issues/new)
