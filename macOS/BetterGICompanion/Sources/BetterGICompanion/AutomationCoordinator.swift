import CoreGraphics
import Combine
import Foundation

/// Coordinates window capture, screen recognition, and opt-in keyboard actions.
@MainActor
final class AutomationCoordinator: ObservableObject {
    @Published var autoPickEnabled = false
    @Published var autoDialogueEnabled = false
    @Published private(set) var isRunning = false
    @Published private(set) var status = "Automation is stopped."

    private let capture: GameCapture
    private let permissions: Permissions
    private let analyzer = ScreenAnalyzer()
    private let keyboard = KeyboardInput()
    private var captureTask: Task<Void, Never>?
    private var activeRunID: UUID?
    private var lastActionDate = Date.distantPast

    /// Creates a coordinator that uses the shared capture and permission state.
    init(capture: GameCapture, permissions: Permissions) {
        self.capture = capture
        self.permissions = permissions
    }

    /// Starts polling the selected game window if required permissions are granted.
    func start() {
        guard !isRunning else {
            return
        }
        permissions.refresh()
        guard permissions.screenCaptureGranted, permissions.accessibilityGranted else {
            status = "Grant Screen Recording and Accessibility permissions first."
            return
        }
        guard capture.selectedWindowID != nil else {
            status = "Select the PlayCover game window first."
            return
        }
        guard autoPickEnabled || autoDialogueEnabled else {
            status = "Enable at least one automation before starting."
            return
        }

        let runID = UUID()
        activeRunID = runID
        isRunning = true
        status = "Watching the selected game window."
        captureTask = Task {
            await runCaptureLoop(runID: runID)
        }
    }

    /// Stops capture and prevents further key events.
    func stop() {
        activeRunID = nil
        captureTask?.cancel()
        captureTask = nil
        isRunning = false
        status = "Automation is stopped."
    }

    /// Captures and analyzes frames until this run is cancelled or fails.
    private func runCaptureLoop(runID: UUID) async {
        defer {
            if activeRunID == runID {
                activeRunID = nil
                isRunning = false
                captureTask = nil
            }
        }

        while !Task.isCancelled && activeRunID == runID {
            do {
                let image = try await capture.captureSelectedWindow()
                guard activeRunID == runID else {
                    break
                }
                let analysis = try analyzer.analyze(image: image)
                await performFirstAllowedAction(in: analysis.actions, runID: runID)
                if activeRunID == runID && autoPickEnabled && !analysis.pickupPromptDetected {
                    let recognizedText = analysis.pickupAreaText
                        .prefix(5)
                        .joined(separator: ", ")
                    let detail = recognizedText.isEmpty ? "none" : recognizedText
                    status = "No pickup F detected. OCR near prompt: \(detail)"
                }
                try await Task.sleep(for: .milliseconds(650))
            } catch is CancellationError {
                break
            } catch {
                if activeRunID == runID {
                    status = "Capture or recognition failed: \(error.localizedDescription)"
                }
                break
            }
        }
    }

    /// Sends one enabled action if this run is still active and its cooldown elapsed.
    private func performFirstAllowedAction(in actions: [GameAction], runID: UUID) async {
        guard activeRunID == runID, Date().timeIntervalSince(lastActionDate) >= 0.8 else {
            return
        }

        if autoPickEnabled, actions.contains(where: { if case .pickUp = $0 { true } else { false } }) {
            do {
                guard activeRunID == runID else {
                    return
                }
                try await keyboard.pressUnideskPickup()
                guard activeRunID == runID else {
                    return
                }
            } catch {
                if activeRunID == runID {
                    status = "Could not send pickup input: \(error.localizedDescription)"
                }
                return
            }
            lastActionDate = Date()
            status = "Pickup prompt detected; sent F through UnideskInput."
        } else if autoDialogueEnabled,
                  actions.contains(where: { if case .advanceDialogue = $0 { true } else { false } }) {
            do {
                guard activeRunID == runID else {
                    return
                }
                try await keyboard.pressDialogueAdvance()
                guard activeRunID == runID else {
                    return
                }
            } catch {
                if activeRunID == runID {
                    status = "Could not send dialogue input: \(error.localizedDescription)"
                }
                return
            }
            lastActionDate = Date()
            status = "Dialogue text detected; sent Space."
        }
    }
}
