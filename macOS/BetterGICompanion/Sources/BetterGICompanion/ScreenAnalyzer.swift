import CoreGraphics
import Foundation
import Vision

/// An action suggested by the first-pass screen recognizer.
enum GameAction {
    case pickUp
    case advanceDialogue
}

/// Detects conservative interaction prompts from the captured game window.
struct ScreenAnalyzer {
    /// Recognizes the default F pickup prompt and dialogue text in the lower screen.
    func detectActions(in image: CGImage) throws -> [GameAction] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US", "zh-Hans"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])

        let observations = request.results ?? []
        let hasPickupPrompt = observations.contains { observation in
            guard let text = observation.topCandidates(1).first?.string else {
                return false
            }

            let normalizedText = text
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .uppercased()
            let box = observation.boundingBox
            return normalizedText == "F"
                && box.midX > 0.62
                && box.midY > 0.12
                && box.midY < 0.86
        }

        var actions: [GameAction] = []
        if hasPickupPrompt {
            actions.append(.pickUp)
        }

        let lowerDialogueLines = observations.filter { observation in
            guard let text = observation.topCandidates(1).first?.string else {
                return false
            }
            return text.count >= 2
                && observation.boundingBox.midY < 0.34
                && observation.boundingBox.midX > 0.10
                && observation.boundingBox.midX < 0.88
        }
        if !hasPickupPrompt && lowerDialogueLines.count >= 2 {
            actions.append(.advanceDialogue)
        }

        return actions
    }
}
