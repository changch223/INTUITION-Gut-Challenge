//
//  CoinWallet.swift
//  BoomOrBonus
//
//  The persistent coin balance. Coins used to live and die inside one run (`RunState.coins`);
//  the wallet carries them across runs, which is what makes coin packs (consumables) sellable.
//
//  One balance, shared by both modes. The active run mirrors it:
//  - a run starts (or is restored) with `run.coins = balance` — GameViewModel seeds it;
//  - everything the run earns or spends flows back through GameViewModel's save points
//    (`sync(to:)`), so the two never drift apart while playing;
//  - a verified coin-pack purchase credits the wallet directly (PurchaseManager), and the run
//    adopts the new balance at the next sync point (GameViewModel pulls it back in).
//
//  UserDefaults, like the remove-ads entitlement cache: the balance must be readable
//  synchronously at run creation, before anything has been awaited.
//

import Foundation
import SwiftUI

@MainActor
final class CoinWallet: ObservableObject {
    static let shared = CoinWallet()

    private static let key = "wallet.coins"

    /// The current balance. Starts from UserDefaults; every change is written back at once.
    @Published private(set) var balance: Int

    private init() {
        balance = UserDefaults.standard.integer(forKey: Self.key)
    }

    /// The run's coin count is the truth while playing: GameViewModel calls this at its save
    /// points (and at run finish) so the wallet follows every earn and spend.
    func sync(to coins: Int) {
        set(coins)
    }

    /// A verified coin-pack purchase lands here. The active run adopts the topped-up balance at
    /// its next pull point, and the next run starts from it.
    func credit(_ amount: Int) {
        guard amount > 0 else { return }
        set(balance + amount)
    }

    private func set(_ value: Int) {
        let clamped = max(0, value)
        guard clamped != balance else { return }
        balance = clamped
        UserDefaults.standard.set(clamped, forKey: Self.key)
    }
}
