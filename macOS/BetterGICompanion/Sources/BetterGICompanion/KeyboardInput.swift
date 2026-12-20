import CoreGraphics
import Foundation

/// Posts a single key press to the currently focused application.
struct KeyboardInput {
    /// Posts a key-down and key-up event with a short interval for game input handling.
    func press(_ keyCode: CGKeyCode) async throws {
        guard let keyDown = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: true
        ),
        let keyUp = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: false
        ) else {
            throw KeyboardInputError.eventCreationFailed
        }

        keyDown.post(tap: .cghidEventTap)
        try? await Task.sleep(for: .milliseconds(60))
        keyUp.post(tap: .cghidEventTap)
    }
}

/// Errors surfaced when macOS cannot create a keyboard event.
enum KeyboardInputError: LocalizedError {
    case eventCreationFailed

    var errorDescription: String? {
        "macOS could not create the requested keyboard event."
    }
}
