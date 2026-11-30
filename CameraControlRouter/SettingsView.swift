import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("launcherGridColumns") private var launcherGridColumns = 0
    let openSystemSettings: () -> String?
    let addFirstApp: () -> Void
    @State private var systemSettingsError: String?
    @AppStorage("iconRGB") private var iconRGB = 0x4E3CE6
    @AppStorage("experimentalHardwareNavigation") private var hardwareEnabled = false
    @State private var showingSetup = false
    @State private var addFirstAppAfterSetup = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    ColorPicker("Accent colour", selection: colorBinding($iconRGB), supportsOpacity: false)
                }
                Section("Grid layout") {
                    Picker("Columns", selection: $launcherGridColumns) {
                        Text("Automatic").tag(0)
                        Text("2 columns").tag(2)
                        Text("3 columns").tag(3)
                        Text("4 columns").tag(4)
                    }
                }
                Section("Camera Control setup") {
                    Button("Show Quick Switch setup") { showingSetup = true }
                    if CameraControlAvailability.current == .unavailable {
                        CameraControlCompatibilityNotice()
                    } else {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            systemSettingsError = openSystemSettings()
                        } label: {
                            Label("Open iOS Settings", systemImage: "gearshape")
                        }
                    }
                }
                Section {
                    Link("Browse app URL schemes", destination: URL(string: "https://github.com/bhagyas/app-urls")!)
                } footer: {
                    Text("Find an app URL in the directory, then enter it in Quick Switch.")
                }
                Section("Experimental") {
                    Toggle("Hardware navigation", isOn: $hardwareEnabled)
                        .disabled(CameraControlAvailability.current == .unavailable)
                    Text("Uses the camera while the launcher is active to receive hardware controls. No photos or video are saved.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("My Socials") {
                    Link(destination: URL(string: "https://instagram.com/zennie.co.uk")!) {
                        Label("Instagram", systemImage: "camera.aperture")
                    }
                    Link(destination: URL(string: "https://x.com/spemcoulson")!) {
                        Label("X", systemImage: "arrow.up.right")
                    }
                    Link(destination: URL(string: "https://paypal.me/notzennie")!) {
                        Label("Support me", systemImage: "heart")
                    }
                }
            }
            .navigationTitle("Configure")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(LauncherPalette(system: true, backgroundRGB: 0x0F0D1F,
                              tileRGB: 0xCAB2FC, accentRGB: iconRGB, dark: colorScheme == .dark).tint)
        .interactiveDismissDisabled()
        .fullScreenCover(isPresented: $showingSetup, onDismiss: {
            if addFirstAppAfterSetup {
                addFirstAppAfterSetup = false
                addFirstApp()
            }
        }) {
            FirstRunOnboardingView(
                finish: { shouldAddFirstApp in
                    addFirstAppAfterSetup = shouldAddFirstApp
                    showingSetup = false
                },
                openSystemSettings: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    return openSystemSettings()
                }
            )
        }
        .alert("Unable to open", isPresented: Binding(get: { systemSettingsError != nil }, set: {
            if !$0 { systemSettingsError = nil }
        })) {
            Button("OK", role: .cancel) { systemSettingsError = nil }
        } message: {
            Text(systemSettingsError ?? "")
        }
    }

    private func colorBinding(_ rgb: Binding<Int>) -> Binding<Color> {
        Binding(get: { Color(hex: UInt(rgb.wrappedValue)) }, set: { color in
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            guard UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return }
            func byte(_ value: CGFloat) -> Int { Int((min(1, max(0, value)) * 255).rounded()) }
            rgb.wrappedValue = (byte(red) << 16) | (byte(green) << 8) | byte(blue)
        })
    }
}
