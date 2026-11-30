import Foundation
import LockedCameraCapture
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import AppIntents

struct CameraControlRouterCaptureViewFinder: View {
    let session: LockedCameraCaptureSession

    @State private var hasRequestedOpen = false

    var body: some View {
        TemplateCameraView(session: session)
            .ignoresSafeArea()
            .task {
                await openMainApp()
            }
    }

    @MainActor
    private func openMainApp() async {
        guard !hasRequestedOpen else { return }
        hasRequestedOpen = true

        let triggerID = UUID().uuidString
        let context = CameraControlRouterCameraCaptureContext(triggerID: triggerID, triggeredAt: Date(), source: "capture-extension")
        try? await CameraControlRouterCameraCaptureIntent.updateAppContext(context)
        CameraControlRouterDebugLog.append("Capture extension updated appContext triggerID=\(triggerID)")

        CameraControlRouterDebugLog.append("Capture extension attempting openApplication(for: locked-camera activity)")
        // LockedCameraCapture requires its system activity type for this handoff.
        let activity = NSUserActivity(activityType: NSUserActivityTypeLockedCameraCapture)
        activity.title = "CameraControlRouter Camera Control Launch"
        activity.userInfo = ["triggerID": triggerID]

        do {
            try await session.openApplication(for: activity)
            CameraControlRouterDebugLog.append("Capture extension openApplication call returned without throwing")
        } catch {
            CameraControlRouterDebugLog.append("Capture extension openApplication failed: \(error.localizedDescription)")
            // Keep extension alive with camera UI if handoff fails.
        }
    }
}

private struct TemplateCameraView: UIViewControllerRepresentable {
    let session: LockedCameraCaptureSession
    var sourceType: UIImagePickerController.SourceType = .camera

    init(session: LockedCameraCaptureSession) {
        self.session = session
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let imagePicker = UIImagePickerController()
        imagePicker.sourceType = sourceType
        imagePicker.mediaTypes = [UTType.image.identifier, UTType.movie.identifier]
        imagePicker.cameraDevice = .rear
        return imagePicker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
    }
}
