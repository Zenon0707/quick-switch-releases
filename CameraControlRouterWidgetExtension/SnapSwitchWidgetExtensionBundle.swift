import SwiftUI
import WidgetKit

@main
struct CameraControlRouterWidgetExtensionBundle: WidgetBundle {
    var body: some Widget {
        CameraControlRouterWidget()
        CameraControlRouterCameraControl()
    }
}
