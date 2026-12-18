//
//  HapticManager.swift
//  BoomOrBonus
//
//  Created by chang chiawei on 2025-03-30.
//

import UIKit

class HapticManager {
    static let shared = HapticManager()
    private init() { }

    func playSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    func playError() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }

    /// A fuse tick: firmer with every step.
    func playTick(_ step: Int) {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: min(1, 0.35 + 0.16 * Double(step)))
    }

    func playClick() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}
