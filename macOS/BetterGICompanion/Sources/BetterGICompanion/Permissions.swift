import ApplicationServices
import Combine
import CoreGraphics
import Foundation

/// Reports and requests the macOS permissions required for capture and input.
@MainActor
final class Permissions: ObservableObject {
    @Published private(set) var screenCaptureGranted = CGPreflightScreenCaptureAccess()
    @Published private(set) var accessibilityGranted = AXIsProcessTrusted()

    /// Refreshes permission state after the user changes a setting in System Settings.
    func refresh() {
        screenCaptureGranted = CGPreflightScreenCaptureAccess()
        accessibilityGranted = AXIsProcessTrusted()
    }

    /// Requests macOS screen recording permission.
    func requestScreenCapture() {
        _ = CGRequestScreenCaptureAccess()
        refresh()
    }

    /// Asks macOS to show its Accessibility permission prompt.
    func requestAccessibility() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [promptKey: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        refresh()
    }
}
