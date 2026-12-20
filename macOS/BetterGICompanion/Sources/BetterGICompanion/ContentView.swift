import CoreGraphics
import SwiftUI

/// Presents permissions, window selection, capture preview, and automation controls.
struct ContentView: View {
    @StateObject private var capture: GameCapture
    @StateObject private var permissions: Permissions
    @StateObject private var automation: AutomationCoordinator
    @State private var windowError: String?
    @Environment(\.scenePhase) private var scenePhase

    /// Builds the view model graph shared by the capture and automation controls.
    init() {
        let capture = GameCapture()
        let permissions = Permissions()
        _capture = StateObject(wrappedValue: capture)
        _permissions = StateObject(wrappedValue: permissions)
        _automation = StateObject(
            wrappedValue: AutomationCoordinator(capture: capture, permissions: permissions)
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("BetterGI for macOS")
                .font(.largeTitle.bold())
            Text("Native companion prototype for PlayCover")
                .foregroundStyle(.secondary)

            permissionSection
            windowSection
            automationSection
            previewSection
            Spacer(minLength: 0)
        }
        .padding(24)
        .task {
            permissions.refresh()
            await refreshWindows()
        }
        .onChange(of: capture.selectedWindowID) {
            if automation.isRunning {
                automation.stop()
            }
        }
        .onChange(of: permissions.screenCaptureGranted) {
            if automation.isRunning && !permissions.screenCaptureGranted {
                automation.stop()
            }
        }
        .onChange(of: permissions.accessibilityGranted) {
            if automation.isRunning && !permissions.accessibilityGranted {
                automation.stop()
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                permissions.refresh()
            }
        }
    }

    /// Shows permission status and explicit request actions.
    private var permissionSection: some View {
        GroupBox("macOS permissions") {
            VStack(alignment: .leading, spacing: 10) {
                permissionRow(
                    title: "Screen Recording",
                    granted: permissions.screenCaptureGranted,
                    actionTitle: "Request",
                    action: permissions.requestScreenCapture
                )
                permissionRow(
                    title: "Accessibility",
                    granted: permissions.accessibilityGranted,
                    actionTitle: "Request",
                    action: permissions.requestAccessibility
                )
                Text("After changing permissions, quit and reopen the app if macOS asks.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Lists available windows and allows the user to select a PlayCover target.
    private var windowSection: some View {
        GroupBox("Game window") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Picker("Capture", selection: $capture.selectedWindowID) {
                        Text("Choose a PlayCover window").tag(CGWindowID?.none)
                        ForEach(capture.windows) { window in
                            Text(window.label).tag(Optional(window.id))
                        }
                    }
                    Button("Refresh") {
                        Task { await refreshWindows() }
                    }
                }

                if let windowError {
                    Label(windowError, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Exposes opt-in automation toggles and the start/stop control.
    private var automationSection: some View {
        GroupBox("Automation") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Auto-pickup (detect F prompt)", isOn: $automation.autoPickEnabled)
                    .disabled(automation.isRunning)
                Toggle("Auto-dialogue (advance detected dialogue)", isOn: $automation.autoDialogueEnabled)
                    .disabled(automation.isRunning)

                HStack {
                    Button(automation.isRunning ? "Stop" : "Start") {
                        if automation.isRunning {
                            automation.stop()
                        } else {
                            automation.start()
                        }
                    }
                    .buttonStyle(.borderedProminent)

                    Text(automation.status)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                Text("Keep the PlayCover game focused. Recognition is conservative and may miss prompts; review actions before relying on automation.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Displays the most recent captured frame.
    private var previewSection: some View {
        GroupBox("Capture preview") {
            Group {
                if let image = capture.previewImage {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 300)
                        .frame(maxWidth: .infinity)
                } else {
                    ContentUnavailableView(
                        "No capture yet",
                        systemImage: "viewfinder",
                        description: Text("Select a game window, grant Screen Recording, then start automation.")
                    )
                    .frame(height: 180)
                }
            }
        }
    }

    /// Renders a permission state and its request button when needed.
    private func permissionRow(
        title: String,
        granted: Bool,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Label(title, systemImage: granted ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(granted ? Color.green : Color.primary)
            Spacer()
            if !granted {
                Button(actionTitle, action: action)
            }
        }
    }

    /// Refreshes the selectable window list and reports capture errors in the view.
    private func refreshWindows() async {
        do {
            try await capture.refreshWindows()
            windowError = nil
        } catch {
            windowError = error.localizedDescription
        }
    }
}
