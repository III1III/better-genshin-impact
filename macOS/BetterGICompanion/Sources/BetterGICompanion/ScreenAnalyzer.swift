import CoreGraphics
import Foundation
import Vision

/// An action suggested by the first-pass screen recognizer.
enum GameAction {
    case pickUp
    case advanceDialogue
}

/// Results from a single OCR pass, including text useful for diagnosing missed prompts.
struct ScreenAnalysis {
    let actions: [GameAction]
    let pickupAreaText: [String]
    let pickupPromptDetected: Bool
}

/// Detects conservative interaction prompts from the captured game window.
struct ScreenAnalyzer {
    /// Recognizes the default F pickup prompt and dialogue text in the lower screen.
    func analyze(image: CGImage) throws -> ScreenAnalysis {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US", "zh-Hans"]
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])

        let observations = request.results ?? []
        let pickupAreaObservations = observations.filter { observation in
            let box = observation.boundingBox
            return box.midX > 0.40
                && box.midY > 0.12
                && box.midY < 0.86
        }
        let pickupAreaText = pickupAreaObservations.compactMap {
            $0.topCandidates(1).first?.string
        }
        let hasPickupPrompt = pickupAreaObservations.contains { observation in
            guard let text = observation.topCandidates(1).first?.string else {
                return false
            }

            let normalizedText = text
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .uppercased()
            let box = observation.boundingBox
            // The interaction prompt in PlayCover captures can sit near the screen center.
            return normalizedText == "F" && box.midX > 0.40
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

        return ScreenAnalysis(
            actions: actions,
            pickupAreaText: pickupAreaText,
            pickupPromptDetected: hasPickupPrompt
        )
    }
}
