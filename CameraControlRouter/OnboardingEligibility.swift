import Foundation

enum OnboardingEligibility {
    static func shouldShow(completed: Bool, hadCameraAuthorization: Bool, savedValues: [String: Any]) -> Bool {
        // Use persisted values, since AppStorage also supplies unpersisted defaults.
        let legacyKeys = [
            "configuredApps", "configuredGridV1", "primaryButtonURL", "cameraLaunchMethod",
            "backgroundRGB", "iconRGB", "tileRGB", "primaryButtonTitle", "wallpaper"
        ]
        return !completed && !hadCameraAuthorization && !legacyKeys.contains { savedValues[$0] != nil }
    }
}
