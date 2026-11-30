# Quick Switch — technical notes

A personally sideloaded iOS app selector for Camera Control. The app uses a locked camera capture extension to launch its main SwiftUI grid; the large Camera button can launch Apple's Camera directly or use a Shortcut/URL fallback.

## Recorded result — 27 November 2026

On a physical iPhone Duo, the user confirmed that pressing Camera Control opens the Quick Switch grid and tapping Open Camera opens stock Camera directly. After removing the main app’s idle camera session, the user confirmed the flow still works and the camera activity indicator no longer disrupts the Dynamic Island while the grid is open.

The earlier Quick Switch Camera Control app-selector launch and grid-to-app URL handoffs were also confirmed by the user as fast and working on Duo. The user confirmed that the Shortcut fallback opens stock Camera but visibly passes through Shortcuts. `camera://` and `camera://configuration?capturemode=photo&capturedevice=back` were tried on Duo in Quick Switch and Safari and did not open Camera successfully.

## Direct Camera method

The main button defaults to **Direct Camera**. It looks up the private Objective-C class `LSApplicationWorkspace` and `defaultWorkspace` and `openApplicationWithBundleID:` at runtime, checks availability, and requests a launch of `com.apple.camera`. A return value indicating acceptance does not independently prove a visible app transition. If lookup fails or the method returns false, Quick Switch explains how to select the fallback from the primary button editor.

This is an **undocumented private API**: behavior can change or disappear with iOS updates, and it is not suitable for App Store distribution. The implementation does not attempt to bypass sandbox restrictions or use forged/private entitlements. Runtime checks cannot guarantee that Apple will preserve the method's signature or behavior.

In the Open Camera button’s context menu → Edit primary button → Method, choose **Shortcut or URL** to use the existing fallback. With the URL empty, it runs a personal Shortcut named `Quick Switch Camera`; create that Shortcut with **Open App → Camera**. A custom URL can be entered instead. Existing app-grid settings and the stored fallback URL are retained.

## Setup

Open `CameraControlRouter.xcodeproj` in Xcode. Choose the same development team for the app, widget extension, and capture extension; connect and trust the iPhone, enable Developer Mode if requested, and run the app. Select Quick Switch in the iPhone's Camera Control settings. Camera permission is requested only when optional hardware navigation is enabled. Device signing and personal-team provisioning may expire and require a rebuild.

The capture extension briefly presents a camera view before handing off to the main app. Apple documents that locked camera capture extensions must promptly provide an active camera experience; transitions and unlock requirements are controlled by iOS. The main app does not run a capture session in the grid unless experimental hardware navigation is enabled. That mode stops its session before handing off to another app. No photos or videos are saved.

## Source and attribution

Quick Switch is developed and maintained by [Zenon0707](https://github.com/Zenon0707).

Project structure and portions of the capture extension, intent, and widget were derived from Kyle Worrall's [SnapSwitch](https://github.com/kylewhirl/SnapSwitch), licensed under MIT. The original license is preserved in `SNAPSWITCH_LICENSE`.

Apple references: [Locked Camera Capture](https://developer.apple.com/documentation/lockedcameracapture/creating-a-camera-experience-for-the-lock-screen), [Camera Control](https://developer.apple.com/documentation/avfoundation/enhancing-your-app-experience-with-the-camera-control), and [Shortcuts URL scheme](https://support.apple.com/guide/shortcuts/run-a-shortcut-using-a-url-scheme-apd624386f42/ios).


The app also uses the same private launch mechanism when you tap Open iOS Settings in Configure. Camera Control support is inferred from the public AVCaptureSession.supportsControls capability, without requesting permission or starting capture; this does not prove the app is assigned to Camera Control. Do not confuse successful return values with confirmed visible transitions. Device-specific results do not establish general iOS compatibility.
