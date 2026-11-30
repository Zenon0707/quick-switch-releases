import AppIntents
import Foundation

let CameraControlRouterCameraControlActivityType = "com.example.CameraControlRouter.cameraControlLaunch"

@available(iOS 18.0, *)
struct CameraControlRouterCameraCaptureIntent: CameraCaptureIntent {
    typealias AppContext = CameraControlRouterCameraCaptureContext

    static var title: LocalizedStringResource = "Open Quick Switch"
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        let context = CameraControlRouterCameraCaptureContext(triggerID: UUID().uuidString, triggeredAt: Date(), source: "control-intent")
        try? await Self.updateAppContext(context)
        CameraControlRouterDebugLog.append("CameraCaptureIntent perform(): updated appContext triggerID=\(context.triggerID)")
        return .result()
    }
}

@available(iOS 18.0, *)
struct CameraControlRouterCameraCaptureContext: Codable, Sendable {
    let triggerID: String
    let triggeredAt: Date
    let source: String

    enum CodingKeys: String, CodingKey {
        case triggerID
        case triggeredAt
        case source
    }

    nonisolated init(triggerID: String, triggeredAt: Date, source: String) {
        self.triggerID = triggerID
        self.triggeredAt = triggeredAt
        self.source = source
    }

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        triggerID = try container.decode(String.self, forKey: .triggerID)
        triggeredAt = try container.decode(Date.self, forKey: .triggeredAt)
        source = try container.decode(String.self, forKey: .source)
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(triggerID, forKey: .triggerID)
        try container.encode(triggeredAt, forKey: .triggeredAt)
        try container.encode(source, forKey: .source)
    }
}
