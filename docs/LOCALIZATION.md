# Localization workflow

Quick Switch keeps English as the canonical source language and Norwegian Bokmål (`nb`) as its existing translation. The app and Camera Control widget use Xcode String Catalogs. The main app and capture extension also localize permission descriptions in their own `nb.lproj/InfoPlist.strings` files.

## Audit after changing copy

Run this from the project directory:

```sh
python3 scripts/localization_audit.py
```

The audit reads the existing catalogs without editing them or contacting a service. It reports Bokmål entries that are missing, empty, still equal to the English source, or marked for review; checks format placeholders (such as `%@` and `%d`) across translated values and plural variants; confirms English is the catalog source language; requires an `other` form in translated plural groups, and verifies that app/widget catalogs and both permission localization files are present.

For a comparison against an earlier project snapshot, provide a directory containing the old catalogs at the same relative paths:

```sh
python3 scripts/localization_audit.py --baseline-dir /path/to/previous/CameraControlRouter
```

This reports new and removed keys and changed English source text. Warnings are review prompts; they do not automatically mean a translation is wrong. The script exits unsuccessfully only for structural or placeholder errors and missing required target resources.

## Incremental translation in Xcode

Open each existing `.xcstrings` file in Xcode and review the Bokmål column after changing English text. Translate only new or changed source entries in the existing `nb` locale, then mark reviewed translations as translated. Xcode's catalog export/import workflow can also be used to prepare a small batch: export the existing catalog, filter to untranslated or changed entries, translate just those rows, and import the reviewed result. Keep the source language as English and merge the results into the same catalogs so existing Bokmål wording and metadata remain intact. After the interface strings are final, add the approved locale in Xcode and run the audit with `--locale <code>`. Prepare the batch from the changed or missing catalog entries and translate the XLIFF locally. Keep XLIFF source, identifiers and inline placeholder markup intact. Import the reviewed file in Xcode and rerun the audit before committing. Keep the Quick Switch brand unchanged and leave user-entered names and URLs in app data, outside the catalogs.

The script does not translate text, infer translator quality, or alter catalog files. It gives reliable mechanical checks for missing coverage, source changes when a baseline is supplied, state markers, placeholders, and plural leaves. Review meaning, tone, terminology, and screen fit in Xcode. Accessibility labels and hints are ordinary localized strings when supplied as keys; verify that each new user-facing accessibility string is represented in the relevant target catalog. The audit confirms target catalog presence, not that every SwiftUI accessibility call is translated. Verify permission prompt wording separately in both `InfoPlist.strings` files because those resources are not String Catalog entries.

## Simulator language checks

In the scheme’s Run options, select Xcode’s doubled-length pseudolanguage to check wrapping and the right-to-left pseudolanguage to check layout direction. Repeat in folded and unfolded Duo layouts at standard and accessibility text sizes. Check launcher labels, contextual menus, the editing sheet and Configure, then run with Norwegian Bokmål to check the actual wording. Check VoiceOver reading order and labels separately. Check permission descriptions with a fresh permission state and verify the widget strings in the Camera Control picker when a physical device is available.

## Resource ownership

| Resource | Used by |
| --- | --- |
| `CameraControlRouter/Localizable.xcstrings` | Main app interface and app accessibility copy |
| `CameraControlRouterWidgetExtension/Localizable.xcstrings` | Camera Control widget and widget accessibility copy |
| `CameraControlRouter/nb.lproj/InfoPlist.strings` | Main app permission/system-facing descriptions |
| `CameraControlRouterCaptureExtension/nb.lproj/InfoPlist.strings` | Capture extension permission/system-facing descriptions |

When adding user-visible text to an extension, ensure its target has the relevant localized catalog or resource. Do not assume the app target's resources are inherited by extensions.

The release-candidate audit reports three identical-text warnings for Norwegian Bokmål. “App” and “Video” are standard Bokmål terms, and “Shopping” is an accepted loanword in this icon-picker context. The reviewed translations remain unchanged. Treat these warnings as review prompts when rerunning the audit.
