import AVFoundation
import AVKit
import SwiftUI
import UIKit
import os

/// Opt-in experiment. The stable launcher never creates this camera session.
/// No still images or video are requested, recorded, or retained.
@MainActor @Observable final class HardwareNavigationState {
    private(set) var selectedIndex: Int?
    private var driver: HardwareCaptureDriver?
    private var generation = 0
    private var pressBegan = false

    func start(titles: [String]) {
        guard driver == nil, !titles.isEmpty else { return }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else { return }
        generation += 1
        let currentGeneration = generation
        let driver = HardwareCaptureDriver()
        self.driver = driver
        driver.start(titles: titles, selection: { [weak self] index in
            guard let self, self.generation == currentGeneration,
                  self.selectedIndex != nil, titles.indices.contains(index) else { return }
            self.selectedIndex = index
        }, completion: { [weak self] ready in
            guard let self, self.generation == currentGeneration else { return }
            if ready {
                self.selectedIndex = 0
            } else {
                self.stop()
            }
        })
    }

    /// Require a complete press after readiness. A late release from the
    /// original app-launch press must never open Camera unexpectedly.
    func handle(_ event: AVCaptureEvent, activate: (Int) -> Void) {
        guard let index = selectedIndex else { pressBegan = false; return }
        switch event.phase {
        case .began: pressBegan = true
        case .cancelled: pressBegan = false
        case .ended:
            guard pressBegan else { return }
            pressBegan = false
            activate(index)
        @unknown default: pressBegan = false
        }
    }

    /// Stop the camera before handing off to another app, not merely after
    /// the scene enters the background. Cancellation invalidates late events.
    func stop(then completion: @escaping () -> Void = {}) {
        generation += 1
        selectedIndex = nil
        pressBegan = false
        let previous = driver
        driver = nil
        if let previous { previous.stop(completion: completion) }
        else { HardwareCaptureDriver.afterPendingOperations(completion) }
    }
}

/// All capture configuration and start/stop operations share a serial queue.
private final class HardwareCaptureDriver: NSObject, AVCaptureSessionControlsDelegate {
    private let session = AVCaptureSession()
    private let logger = Logger(subsystem: "com.example.CameraControlRouter", category: "HardwareNavigation")
    // Shared across driver instances: a new session cannot start ahead of
    // the previous instance's queued stop during a quick foreground change.
    private static let queue = DispatchQueue(label: "QuickSwitch.experimental.camera")
    private var queue: DispatchQueue { Self.queue }

    static func afterPendingOperations(_ completion: @escaping @MainActor () -> Void) {
        queue.async { DispatchQueue.main.async { completion() } }
    }

    func start(titles: [String], selection: @escaping @MainActor (Int) -> Void,
               completion: @escaping @MainActor (Bool) -> Void) {
        queue.async { [self] in
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device) else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            session.beginConfiguration()
            guard session.canAddInput(input) else {
                session.commitConfiguration()
                DispatchQueue.main.async { completion(false) }
                return
            }
            session.addInput(input)
            let output = AVCapturePhotoOutput()
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                DispatchQueue.main.async { completion(false) }
                return
            }
            session.addOutput(output)
            guard session.supportsControls else {
                session.commitConfiguration()
                DispatchQueue.main.async { completion(false) }
                return
            }
            let picker = AVCaptureIndexPicker(String(localized: "Choose app"),
                symbolName: "square.grid.3x3", localizedIndexTitles: titles)
            picker.setActionQueue(queue) { index in
                DispatchQueue.main.async { selection(index) }
            }
            session.setControlsDelegate(self, queue: queue)
            guard session.canAddControl(picker) else {
                session.commitConfiguration()
                DispatchQueue.main.async { completion(false) }
                return
            }
            session.addControl(picker)
            session.commitConfiguration()
            session.startRunning()
            let ready = session.isRunning
            logger.notice("Hardware capture running: \(ready, privacy: .public)")
            DispatchQueue.main.async { completion(ready) }
        }
    }

    func stop(completion: @escaping @MainActor () -> Void) {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
            session.setControlsDelegate(nil, queue: nil)
            // Explicitly release the camera inputs, outputs and controls before
            // handing off or allowing another driver to start on this queue.
            session.beginConfiguration()
            for control in session.controls { session.removeControl(control) }
            for output in session.outputs { session.removeOutput(output) }
            for input in session.inputs { session.removeInput(input) }
            session.commitConfiguration()
            logger.notice("Hardware capture stopped; running: \(self.session.isRunning, privacy: .public)")
            DispatchQueue.main.async { completion() }
        }
    }

    func sessionControlsDidBecomeActive(_ session: AVCaptureSession) {}
    func sessionControlsWillEnterFullscreenAppearance(_ session: AVCaptureSession) {}
    func sessionControlsWillExitFullscreenAppearance(_ session: AVCaptureSession) {}
    func sessionControlsDidBecomeInactive(_ session: AVCaptureSession) {}
}
