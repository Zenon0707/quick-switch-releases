# Quick Switch

Turn Camera Control into a customisable app launcher, with Camera always one tap away.

**[Download Quick Switch — V1.0.1 AltS (.ipa)](https://github.com/Zenon0707/quick-switch-releases/releases/download/V1.0.1AltS/QuickSwitch-V1.0.1AltS.ipa)** · [Release notes](https://github.com/Zenon0707/quick-switch-releases/releases/tag/V1.0.1AltS)

Unsigned release candidate for AltStore Classic.

<p align="center">
  <img src="screenshots/welcome.png" width="23%" alt="Quick Switch welcome screen" />
  <img src="screenshots/launcher-folded.png" width="23%" alt="Quick Switch folded launcher" />
  <img src="screenshots/launcher-unfolded.png" width="48%" alt="Quick Switch unfolded launcher" />
</p>

- Shortcuts-inspired cards, custom colours and native drag-to-reorder on iOS 27.
- Adaptive grid for folded and unfolded iPhone Duo.
- App URL autocomplete and configurable Camera shortcut.
- English and Norwegian Bokmål.

## Install

Download the IPA above and import it into AltStore Classic. Keep both extensions when signing. A free account needs three available App IDs and regular refreshes. Alternatively, build from Xcode:

Requires an iPhone with Camera Control for hardware-button launching. Tested on iPhone Duo; other devices remain unverified.

1. Open `CameraControlRouter.xcodeproj` in Xcode 27.2.
2. Select your development team for the app and both extensions.
3. Build and run on your iPhone. Enable Developer Mode if prompted.
4. In Settings → Camera → Camera Control → Launch Camera, select Quick Switch.

Tap + to add an app. Enter its name and URL, or choose a suggested URL. Hold a card to edit it. Unrecognised URLs are flagged but can still be saved.

## App launching

Regular apps and personal Shortcuts open through URL schemes or web links. For a named Shortcut, use `shortcuts://run-shortcut?name=My%20Shortcut`. Known URLs are suggested locally; the community directory can refresh over Wi-Fi.

The Camera button uses a typed Objective-C bridge to the undocumented LaunchServices API to open Apple's Camera directly. This worked on Duo; ordinary `camera://` URLs did not. A personal Shortcut containing **Open App → Camera** is available as a fallback, but may briefly foreground Shortcuts.

This is a sideloaded release candidate, not an App Store build. Private APIs may stop working after iOS updates. Hardware navigation is experimental and requires camera permission.

## Development

This project is primarily LLM-written.

## Licence

MIT. See [LICENSE](LICENSE), [SNAPSWITCH_LICENSE](SNAPSWITCH_LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md).

- [SnapSwitch](https://github.com/kylewhirl/SnapSwitch) — original capture extension architecture.
- [Feather](https://github.com/feathericons/feather) — legacy aperture artwork.
- [AppURLs](https://github.com/bhagyas/app-urls) — community URL catalogue.
