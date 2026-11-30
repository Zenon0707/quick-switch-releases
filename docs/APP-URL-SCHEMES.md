# App URL directory

To add a tile, enter a name, a supported app URL or web link, and choose an icon. The destination app may need to be installed. HTTPS links can open in the browser when the app is unavailable. Examples with `…` require your own URL-encoded values.

**Documented** means the provider publishes support for the format. **Physically tested** refers to a recorded Quick Switch result on an iPhone. **Unverified** includes preset URLs with no specific recorded result. No directory entry was newly verified on physical Duo during this pass.

| App | URL or scheme | Suggested SF Symbol | Source and verification |
| --- | --- | --- | --- |
| Shortcuts | `shortcuts://run-shortcut?name=…` | `wand.and.stars` | Documented. The Camera shortcut fallback worked on Duo in an earlier build. The bare `shortcuts://` preset is unverified separately. [Apple Shortcuts guide](https://support.apple.com/guide/shortcuts/run-a-shortcut-using-a-url-scheme-apd624386f42/ios) |
| Magnifier | `magnifier://` | `plus.magnifyingglass` | Existing bare preset. Unverified. |
| Instagram | `instagram://` | `camera.aperture` | Requested as an editor suggestion. No provider documentation for this bare scheme was located; unverified. |
| Snapchat | `snapchat://` | `camera` | Requested as an editor suggestion. No provider documentation for this bare scheme was located; unverified. |
| X / Twitter | `twitter://` | `xmark` | Requested as an editor suggestion for both aliases. No provider documentation for this bare scheme was located; unverified. |
| Apple Maps | `https://maps.apple.com/…` | `map.fill` | Documented shared links. Existing bare `maps://` preset is unverified separately. [Apple Maps URLs](https://developer.apple.com/documentation/mapkit/unified-map-urls) |
| Music | `music://` | `music.note` | Existing bare preset. Unverified. |
| Google Maps | `comgooglemaps://` | `map.fill` | Documented. Quick Switch result unverified. [Google Maps for iOS](https://developers.google.com/maps/documentation/urls/ios-urlscheme) |
| Waze | `https://waze.com/ul`, `waze://` | `location.fill` | Documented. Quick Switch result unverified. [Waze Deep Links](https://developers.google.com/waze/deeplinks) |
| Spotify | Suggested: `spotify://`; documented content URIs use `spotify:track:…` | `waveform` | The bare suggested URL is unverified. Spotify documents its `spotify:` URI scheme and content links; an earlier Duo configuration worked, but the exact URL was not recorded. [Spotify iOS Content Linking](https://developer.spotify.com/documentation/ios/tutorials/content-linking) |
| Messages | `sms:` | `message.fill` | Documented system scheme. Quick Switch result unverified. [Apple SMS links](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/SMSLinks/SMSLinks.html) |
| Mail | `mailto:…` | `envelope.fill` | Documented system scheme. Opens a compose interface. Quick Switch result unverified. [Apple Mail links](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/MailLinks/MailLinks.html) |

## Contributing an entry

Add the exact scheme or an example with placeholders, a suggested SF Symbol and a provider source. For a physical result, record the app version, iOS version, device model and whether the link opened the app, opened a specific destination or fell back to a browser. Leave personal phone numbers, account names and links out of the example. Keep older results dated so they can be rechecked after updates.

The editor checks normalized app names and aliases first. It can also recognize a known scheme in a URL you entered and suggest its icon; that scheme match never changes the URL. For a known app name, the URL field is filled only when empty, or updated later if it is still marked as an editor suggestion. Editing the URL clears that marker. A selected icon is retained. A community catalogue cache can suggest additional bare URL schemes by exact normalized name. Its refresh is restricted to non-cellular, non-expensive, non-constrained connections with a short timeout; suggestions remain unverified. Suggestions marked unverified are convenient starting points, not a promise that the app will accept that scheme on every iOS version.

For an unlisted non-empty app name, the editor may show an editable candidate such as `exampleapp://`. This is generated from the normalized name and is explicitly marked **Unrecognised or unverified URL**. It is not a verified directory entry, and Quick Switch does not launch anything when it creates or displays the candidate. Review or replace it before saving.

Manually entered URLs are checked against the built-in schemes and the locally cached community catalogue. Unknown schemes remain editable and saveable, with a warning; recognition is not a test of installation or launchability. Named personal Shortcuts use `shortcuts://run-shortcut?name=My%20Shortcut`.
