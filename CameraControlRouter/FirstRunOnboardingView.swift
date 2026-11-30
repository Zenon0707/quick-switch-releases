import SwiftUI
import AVFoundation
import UIKit

struct FirstRunOnboardingView: View {
    let finish: (_ addFirstApp: Bool) -> Void
    let openSystemSettings: () -> String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("iconRGB") private var iconRGB = 0x4E3CE6
    private var palette: LauncherPalette {
        LauncherPalette(system: true, backgroundRGB: 0x0F0D1F, tileRGB: 0xCAB2FC,
                        accentRGB: iconRGB, dark: colorScheme == .dark)
    }
    @State private var page = 0
    @State private var settingsError: String?

    private var pageCount: Int { CameraControlAvailability.current == .unavailable ? 1 : 2 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 7) {
                    ForEach(0..<pageCount, id: \.self) { index in
                        Capsule().fill(index == page ? palette.tint : Color.secondary.opacity(0.22))
                            .frame(width: index == page ? 22 : 7, height: 7)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                Button("Skip") { finish(false) }
                    .font(.body.weight(.medium))
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)

            Group {
                if page == 0 { welcomePage }
                else { cameraControlPage }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 12) {
                if page > 0 {
                    Button("Back") { changePage(to: page - 1) }
                        .buttonStyle(.bordered)
                }

                Button {
                    if page == 0 && pageCount > 1 { changePage(to: 1) }
                    else { finish(true) }
                } label: {
                    Text(page == 0 && pageCount > 1 ? LocalizedStringKey("Get started") : LocalizedStringKey("Continue"))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .modifier(NativeProminentAction(tint: palette.accent))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 22)
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
        .foregroundStyle(.primary)
        .tint(palette.tint)
        .alert("Unable to open", isPresented: Binding(get: { settingsError != nil }, set: {
            if !$0 { settingsError = nil }
        })) {
            Button("OK", role: .cancel) { settingsError = nil }
        } message: {
            Text(settingsError ?? "")
        }
    }

    private var welcomePage: some View {
        onboardingPage {
            QuickSwitchLogo()
                .frame(width: 78, height: 78)
                .accessibilityHidden(true)
            Text("Welcome to Quick Switch.")
                .font(.largeTitle.bold())
                .minimumScaleFactor(0.75)
                .accessibilityAddTraits(.isHeader)
            Text("Your Camera Control shortcut to the apps you use most.")
                .font(.title3)
                .foregroundStyle(.secondary)
            if CameraControlAvailability.current == .unavailable {
                CameraControlCompatibilityNotice()
            }
        }
    }

    private var cameraControlPage: some View {
        onboardingPage {
            CameraControlSetupIllustration()
                .frame(height: 154)
                .accessibilityLabel("Camera Control opens Quick Switch")
            Text("Assign Camera Control")
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
            Text("In iOS Settings, go to Camera → Camera Control → Launch Camera, then select Quick Switch.")
                .font(.body)
                .foregroundStyle(.secondary)
            Button {
                settingsError = openSystemSettings()
            } label: {
                Label("Open iOS Settings", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
            Text("Then press Camera Control to open your launcher.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Continue to the grid to add your first app.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func onboardingPage<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(spacing: 22, content: content)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity, minHeight: 320)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func changePage(to next: Int) {
        if reduceMotion { page = next }
        else { withAnimation(.easeInOut(duration: 0.24)) { page = next } }
    }

}

private struct CameraControlSetupIllustration: View {

    var body: some View {
        HStack(spacing: 26) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24).fill(Color(uiColor: .secondarySystemGroupedBackground))
                        .frame(width: 78, height: 118)
                    Capsule().fill(Color.accentColor)
                        .frame(width: 12, height: 54)
                        .offset(x: 31)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.primary)
                }
                Text("Camera Control").font(.caption)
            }
            Image(systemName: "arrow.right")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.secondary)
            QuickSwitchLogo()
                .frame(width: 72, height: 72)
                .overlay(alignment: .bottom) {
                    Text("Quick Switch").font(.caption).fixedSize()
                        .offset(y: 24)
                }
        }

    }
}

extension Notification.Name {
    static let quickSwitchOnboardingAddFirstApp = Notification.Name("QuickSwitchOnboardingAddFirstApp")
}

/// Public capability signal. This does not start a camera session, add inputs,
/// or request permission. It indicates platform capture-control support, not
/// proof that Quick Switch is selected in Settings.
@MainActor
enum CameraControlAvailability {
    case supported, unavailable, unknown

    static let current: Self = {
        #if targetEnvironment(simulator)
        return .unknown
        #else
        guard UIDevice.current.userInterfaceIdiom == .phone else { return .unavailable }
        return AVCaptureSession().supportsControls ? .supported : .unavailable
        #endif
    }()
}

struct CameraControlCompatibilityNotice: View {
    var body: some View {
        Label("Camera Control unavailable", systemImage: "exclamationmark.circle")
            .font(.headline)
            .foregroundStyle(.primary)
        Text("Quick Switch requires an iPhone with Camera Control to launch from the hardware button. You can still open the app manually.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}
