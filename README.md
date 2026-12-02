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

Hardware-button launching requires an iPhone with Camera Control. Tested on iPhone Duo; other Camera Control-equipped iPhones remain unverified.

### AltStore Classic

1. Download the unsigned `.ipa` above and import it into AltStore Classic.
2. Keep both extensions when prompted. Quick Switch uses **three App IDs** (one for the app and one for each extension), but takes up **one active app slot**. Check **My Apps → View App IDs** if you're short on IDs.
3. With a free Apple Account, signing and App IDs have seven-day expiry periods. To refresh signing before the app expires, connect to your computer running AltServer (same Wi-Fi or USB), then use **My Apps → Refresh All** in AltStore. Background refresh also needs to be able to reach AltServer. See [AltStore's App ID guide](https://faq.altstore.io/altstore-classic/app-ids) and [AltServer guide](https://faq.altstore.io/altstore-classic/altserver).

If iOS says the developer is untrusted, open **Settings → General → VPN & Device Management** and follow the trust prompts for the Apple Account you used to sign the app. The menu name can vary by iOS version. See [AltStore's setup guide](https://faq.altstore.io/altstore-classic/how-to-install-altstore-macos) for Developer Mode and trust steps.

### Build with Xcode

1. Open `CameraControlRouter.xcodeproj` in Xcode 27.2.
2. Select your development team for the app and both extensions.
3. Build and run on your iPhone. Enable Developer Mode if prompted.

### Set up Camera Control

After either install method, go to **Settings → Camera → Camera Control** and select **Quick Switch** under **Launch Camera**. With the phone unlocked, click Camera Control to check that Quick Switch opens, then tap its Camera button to check that Apple's Camera opens.

Tap + to add an app. Enter its name and URL, or choose a suggested URL. Hold a card to edit it. Unrecognised URLs are flagged but can still be saved.

## App launching

Regular apps and personal Shortcuts open through URL schemes or web links. Known URLs are suggested locally; the community directory can refresh over Wi-Fi.

### Run a personal Shortcut

1. In Shortcuts, create a shortcut named **Toggle Torch** and add the **Set Flashlight** action with its mode set to **Toggle**.
2. In Quick Switch, tap **+** and add a card with this URL: `shortcuts://run-shortcut?name=Toggle%20Torch`.
3. Tap the card to run the shortcut.

Use the exact shortcut name and encode spaces as `%20`. This runs through Apple's Shortcuts app and may bring it to the foreground. See [Apple's Shortcut URL guide](https://support.apple.com/en-gb/guide/shortcuts/apd624386f42/10.0/ios/27).

### Open Camera

The Camera button uses a typed Objective-C bridge to the undocumented LaunchServices API to open Apple's Camera directly. This worked on Duo; ordinary `camera://` URLs did not. A personal Shortcut containing **Open App → Camera** is available as a fallback, but may briefly foreground Shortcuts.

This is a sideloaded release candidate, not an App Store build. Private APIs may stop working after iOS updates. Hardware navigation is experimental and requires camera permission.

## Report a bug

[Open a GitHub issue](https://github.com/Zenon0707/quick-switch-releases/issues/new/choose) with your iPhone model, iOS and Quick Switch versions, install method, and steps to reproduce. If you're using iPhone Duo, tell us whether it happened folded, unfolded, or both.

## Development

This project is primarily LLM-written.

## Licence

MIT. See [LICENSE](LICENSE), [SNAPSWITCH_LICENSE](SNAPSWITCH_LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md).

- [SnapSwitch](https://github.com/kylewhirl/SnapSwitch) — original capture extension architecture.
- [Feather](https://github.com/feathericons/feather) — legacy aperture artwork.
- [AppURLs](https://github.com/bhagyas/app-urls) — community URL catalogue.
