import CoreGraphics
import Combine
import Foundation
import ScreenCaptureKit

/// A selectable on-screen window shown by ScreenCaptureKit.
struct GameWindow: Identifiable, Hashable {
    let id: CGWindowID
    let label: String
}

/// Lists PlayCover/game windows and captures the selected window on demand.
@MainActor
final class GameCapture: ObservableObject {
    @Published private(set) var windows: [GameWindow] = []
    @Published var selectedWindowID: CGWindowID?
    @Published private(set) var previewImage: CGImage?

    private var shareableWindows: [CGWindowID: SCWindow] = [:]

    /// Refreshes the list of visible windows without selecting one automatically.
    func refreshWindows() async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        var refreshedWindows: [CGWindowID: SCWindow] = [:]
        let entries = content.windows.compactMap { window -> GameWindow? in
            guard window.isOnScreen, window.frame.width > 0, window.frame.height > 0 else {
                return nil
            }

            refreshedWindows[window.windowID] = window
            let appName = window.owningApplication?.applicationName ?? "Unknown app"
            let title = window.title.flatMap { $0.isEmpty ? nil : $0 }
                ?? "Window \(window.windowID)"
            return GameWindow(id: window.windowID, label: "\(appName) — \(title)")
        }
        .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }

        shareableWindows = refreshedWindows
        windows = entries
        if let selectedWindowID, refreshedWindows[selectedWindowID] == nil {
            self.selectedWindowID = nil
        }
    }

    /// Captures the selected window and publishes the image for preview and analysis.
    func captureSelectedWindow() async throws -> CGImage {
        guard let selectedWindowID,
              let window = shareableWindows[selectedWindowID] else {
            throw GameCaptureError.noWindowSelected
        }

        let filter = SCContentFilter(desktopIndependentWindow: window)
        let configuration = SCStreamConfiguration()
        configuration.width = max(1, Int(window.frame.width * 2))
        configuration.height = max(1, Int(window.frame.height * 2))
        configuration.showsCursor = false
        configuration.capturesAudio = false

        let image = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: configuration
        )
        previewImage = image
        return image
    }
}

/// Errors surfaced by the window capture service.
enum GameCaptureError: LocalizedError {
    case noWindowSelected

    var errorDescription: String? {
        switch self {
        case .noWindowSelected:
            return "Select the PlayCover game window before capturing."
        }
    }
}
