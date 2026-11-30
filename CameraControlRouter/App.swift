import AVFoundation
import LockedCameraCapture
import SwiftUI

@main struct CameraControlRouterApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var probe = LaunchProbe()
    @AppStorage("hasCompletedFirstRunOnboarding") private var hasCompletedFirstRunOnboarding = false
    @AppStorage("experimentalHardwareNavigation") private var hardwareNavigationEnabled = false
    @State private var showingOnboarding = false
    @State private var addFirstAppAfterOnboarding = false
    private let hadCameraAuthorizationBeforeLaunch: Bool

    init() {
        // Capture before ContentView can request camera access on first launch.
        hadCameraAuthorizationBeforeLaunch = AVCaptureDevice.authorizationStatus(for: .video) != .notDetermined
    }

    var body: some Scene {
        WindowGroup {
            ContentView(onboardingPresented: showingOnboarding)
                .environment(probe)
                .fullScreenCover(isPresented: $showingOnboarding, onDismiss: {
                    guard addFirstAppAfterOnboarding else { return }
                    addFirstAppAfterOnboarding = false
                    NotificationCenter.default.post(name: .quickSwitchOnboardingAddFirstApp, object: nil)
                }) {
                    FirstRunOnboardingView(
                        finish: { addFirstApp in completeOnboarding(addFirstApp: addFirstApp) },
                        openSystemSettings: { PrivateCameraLaunch.open(bundleID: "com.apple.Preferences", log: probe.record) }
                    )
                }
                .onContinueUserActivity(NSUserActivityTypeLockedCameraCapture) { activity in
                    probe.record("locked-camera activity id=\(activity.userInfo?["triggerID"] ?? "unknown")")
                }
                .onContinueUserActivity(CameraControlRouterCameraControlActivityType) { activity in
                    probe.record("custom launch activity id=\(activity.userInfo?["triggerID"] ?? "unknown")")
                }
                .task(id: "\(hasCompletedFirstRunOnboarding)-\(hardwareNavigationEnabled)") {
                    // The launcher and stock Camera handoff do not need camera
                    // access. Ask only when the user explicitly enables the
                    // experimental camera-backed hardware-navigation mode.
                    guard CameraControlAvailability.current != .unavailable,
                          hasCompletedFirstRunOnboarding, hardwareNavigationEnabled,
                          AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined else { return }
                    let granted = await AVCaptureDevice.requestAccess(for: .video)
                    probe.record("camera permission granted=\(granted)")
                }
                .task {
                    presentOnboardingForNewInstallIfNeeded()
                    await inspectLaunchContext()
                }
        }
        .onChange(of: scenePhase) { _, phase in probe.record("scene phase=\(String(describing: phase))") }
    }

    private func completeOnboarding(addFirstApp: Bool) {
        addFirstAppAfterOnboarding = addFirstApp
        hasCompletedFirstRunOnboarding = true
        showingOnboarding = false
    }

    /// Older releases had no onboarding marker. Any persisted app setting is
    /// reliable evidence that the app has already been used, so preserve that
    /// install's normal launch even when its settings still equal defaults.
    private func presentOnboardingForNewInstallIfNeeded() {
        guard !hasCompletedFirstRunOnboarding else { return }
        let savedValues = Bundle.main.bundleIdentifier.flatMap {
            UserDefaults.standard.persistentDomain(forName: $0)
        } ?? [:]
        if OnboardingEligibility.shouldShow(completed: false, hadCameraAuthorization: hadCameraAuthorizationBeforeLaunch,
                                            savedValues: savedValues) {
            showingOnboarding = true
        } else {
            hasCompletedFirstRunOnboarding = true
        }
    }

    private func inspectLaunchContext() async {
        guard let context = try? await CameraControlRouterCameraCaptureIntent.appContext else {
            probe.record("no CameraCaptureIntent context"); return
        }
        let latency = Date().timeIntervalSince(context.triggeredAt) * 1000
        probe.record("intent context source=\(context.source), age=\(Int(latency))ms")
    }
}
