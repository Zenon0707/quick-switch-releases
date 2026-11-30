#if !QUICKSWITCH_STORE
import Foundation

/// AltStore-only LaunchServices handoff through the typed Objective-C bridge.
enum PrivateCameraLaunch {
    @MainActor static func run(log: (String) -> Void) -> String? {
        open(bundleID: "com.apple.camera", log: log)
    }

    @MainActor static func open(bundleID: String, log: (String) -> Void) -> String? {
        switch QSOpenPrivateApplication(bundleID) {
        case .accepted:
            log("App launch \(bundleID) returned true")
            return nil
        case .declined:
            log("App launch \(bundleID) returned false")
            return String(localized: "iOS declined the app launch.")
        case .classUnavailable, .methodUnavailable, .signatureMismatch:
            log("Direct launch: class, method or signature unavailable")
            return String(localized: "Direct Camera launch is unavailable on this iOS version.")
        default:
            log("Direct launch: unable to obtain or use workspace")
            return String(localized: "Direct Camera launch is unavailable.")
        }
    }
}
#endif
