import Foundation
import os

enum CameraControlRouterDebugLog {
    private static let logger = Logger(subsystem: "com.example.CameraControlRouter", category: "Debug")

    static func append(_ message: String) {
        let line = "[\(timestamp())] \(message)"
        logger.log("\(line, privacy: .public)")
    }

    private static func timestamp() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: Date())
    }
}
