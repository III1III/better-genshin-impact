import CoreGraphics
import Foundation

/// Posts keyboard events for games running through PlayCover and UnideskInput.
struct KeyboardInput {
    private static let unideskAutomationEventMarker: Int64 = 0x554E494445534B46

    /// Sends F through UnideskInput's explicitly marked automation channel.
    func pressUnideskPickup() async throws {
        try await press(3, unideskAutomation: true)
    }

    /// Sends Space through the regular foreground keyboard event path.
    func pressDialogueAdvance() async throws {
        try await press(49)
    }

    /// Posts a key-down and key-up event with a short interval for game input handling.
    private func press(_ keyCode: CGKeyCode, unideskAutomation: Bool = false) async throws {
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

        if unideskAutomation {
            keyDown.setIntegerValueField(.eventSourceUserData, value: Self.unideskAutomationEventMarker)
            keyUp.setIntegerValueField(.eventSourceUserData, value: Self.unideskAutomationEventMarker)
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
