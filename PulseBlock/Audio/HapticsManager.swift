import UIKit

final class HapticsManager {
    static let shared = HapticsManager()

    var isEnabled: Bool {
        get { !UserDefaults.standard.bool(forKey: "PulseBlock.hapticsDisabled") }
        set { UserDefaults.standard.set(!newValue, forKey: "PulseBlock.hapticsDisabled") }
    }

    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        selectionGenerator.prepare()
        lightGenerator.prepare()
        mediumGenerator.prepare()
        softGenerator.prepare()
        notificationGenerator.prepare()
    }

    /// Crisp tactile rotary dial click (major notches get a subtle weighted thump).
    func dialTick(major: Bool = false) {
        guard isEnabled else { return }
        if major {
            lightGenerator.impactOccurred(intensity: 0.72)
            lightGenerator.prepare()
        } else {
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
        }
    }

    func softTap() {
        guard isEnabled else { return }
        softGenerator.impactOccurred(intensity: 0.65)
        softGenerator.prepare()
    }

    func tap() {
        guard isEnabled else { return }
        lightGenerator.impactOccurred(intensity: 0.7)
        lightGenerator.prepare()
    }

    func impact() {
        guard isEnabled else { return }
        mediumGenerator.impactOccurred(intensity: 0.85)
        mediumGenerator.prepare()
    }

    func success() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }
}
