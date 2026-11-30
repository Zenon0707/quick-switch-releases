import Foundation
import ObjectiveC.runtime

/// Uses private LaunchServices APIs to open an application by bundle identifier.
/// This relies on undocumented iOS interfaces and may stop working on any iOS release.
enum PrivateCameraLaunch {
    @MainActor static func run(log: (String) -> Void) -> String? {
        open(bundleID: "com.apple.camera", log: log)
    }

    @MainActor static func open(bundleID: String, log: (String) -> Void) -> String? {
        guard let cls = NSClassFromString("LSApplicationWorkspace") else {
            log("Camera launch: class unavailable")
            return String(localized: "Direct Camera launch is unavailable on this iOS version.")
        }
        let factory = NSSelectorFromString("defaultWorkspace")
        guard let factoryMethod = class_getClassMethod(cls, factory) else {
            log("Camera launch: workspace method unavailable")
            return String(localized: "Direct Camera launch is unavailable.")
        }
        typealias Factory = @convention(c) (AnyClass, Selector) -> Unmanaged<AnyObject>?
        let make = unsafeBitCast(method_getImplementation(factoryMethod), to: Factory.self)
        guard let workspace = make(cls, factory)?.takeUnretainedValue() else {
            log("Camera launch: no workspace")
            return String(localized: "Direct Camera launch is unavailable.")
        }
        let selector = NSSelectorFromString("openApplicationWithBundleID:")
        guard let method = class_getInstanceMethod(cls, selector), workspace.responds(to: selector) else {
            log("Camera launch: method unavailable")
            return String(localized: "Direct Camera launch is unavailable on this iOS version.")
        }
        typealias Open = @convention(c) (AnyObject, Selector, NSString) -> Bool
        let open = unsafeBitCast(method_getImplementation(method), to: Open.self)
        let accepted = open(workspace, selector, bundleID as NSString)
        log("App launch \(bundleID) returned \(accepted)")
        return accepted ? nil : String(localized: "iOS declined the app launch.")
    }
}
