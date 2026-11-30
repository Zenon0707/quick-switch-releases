import SwiftUI
import WidgetKit

struct CameraControlRouterCameraControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.example.CameraControlRouter.camera-control") {
            ControlWidgetButton(action: CameraControlRouterCameraCaptureIntent()) {
                Label("Open Quick Switch", systemImage: "camera")
            }
        }
        .displayName("Quick Switch")
        .description("Launches Quick Switch from Camera Control.")
    }
}
