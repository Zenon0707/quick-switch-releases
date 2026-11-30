import ExtensionKit
import Foundation
import LockedCameraCapture
import SwiftUI

@main
struct CameraControlRouterCaptureExtension: LockedCameraCaptureExtension {
    var body: some LockedCameraCaptureExtensionScene {
        LockedCameraCaptureUIScene { session in
            CameraControlRouterCaptureViewFinder(session: session)
        }
    }
}
