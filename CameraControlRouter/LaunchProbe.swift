import Observation
import os
import Foundation

@MainActor @Observable final class LaunchProbe {
    private let logger = Logger(subsystem: "com.example.CameraControlRouter", category: "Probe")
    private let launchStarted = ContinuousClock.now
    private var recordedFirstAppearance = false

    /// This is the SwiftUI appearance milestone, not a measured first
    /// rendered frame or hardware-to-interactive time.
    func markGridAppeared() {
        guard !recordedFirstAppearance else { return }
        recordedFirstAppearance = true
        let elapsed = launchStarted.duration(to: .now)
        let milliseconds = Double(elapsed.components.seconds) * 1000 +
            Double(elapsed.components.attoseconds) / 1e15
        logger.notice("launcher appearance after probe init: \(milliseconds, privacy: .public) ms")
    }

    func record(_ message: String) {
        logger.debug("\(message, privacy: .private)")
    }
}
