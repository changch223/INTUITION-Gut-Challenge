//
//  PurchaseManager.swift
//  BoomOrBonus
//
//  StoreKit 2 purchases. One non-consumable for now: 「去除廣告」 (remove ads).
//  Owning it turns off the interstitial (before the result sheet) and the banners (shop / result)
//  for good. The rewarded ad on the fail sheet is the player's own choice and stays available.
//
//  The entitlement is verified from StoreKit at launch and mirrored into UserDefaults, so the ad
//  managers can check it synchronously (`adsRemovedCached`) before the first verification of a
//  session finishes, and so a verified purchase keeps working offline.
//
//  Coin packs are deliberately not sold yet: coins live inside a run (`RunState.coins`) and do not
//  persist between runs, so selling them needs a wallet design first (see the monetization plan).
//

import StoreKit
import SwiftUI

@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    /// App Store Connect product ID of the remove-ads non-consumable (price is set there: ¥500).
    static let removeAdsID = "intuition.removeads"
    private static let cacheKey = "iap.removeAds"

    /// True once the remove-ads purchase is owned. Starts from the cache; StoreKit verification corrects it.
    @Published private(set) var adsRemoved: Bool
    @Published private(set) var product: Product?
    @Published private(set) var purchasing = false
    @Published private(set) var purchaseFailed = false

    /// Synchronous check for the ad managers, which cannot await StoreKit.
    static var adsRemovedCached: Bool { UserDefaults.standard.bool(forKey: cacheKey) }

    private var started = false
    private var updatesTask: Task<Void, Never>?

    private init() {
        adsRemoved = UserDefaults.standard.bool(forKey: Self.cacheKey)
    }

    /// Call once at launch (GameScreen's task, next to ConsentManager.start()).
    func start() {
        guard !started else { return }
        started = true
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                await self?.refreshEntitlement()
            }
        }
        Task { await loadProduct() }
        Task { await refreshEntitlement() }
    }

    func loadProduct() async {
        product = try? await Product.products(for: [Self.removeAdsID]).first
    }

    func refreshEntitlement() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.removeAdsID, transaction.revocationDate == nil {
                owned = true
            }
        }
        setAdsRemoved(owned)
    }

    /// True when the purchase went through. A cancel or a pending (ask-to-buy) approval is not a failure.
    func buyRemoveAds() async -> Bool {
        guard let product else { purchaseFailed = true; return false }
        purchasing = true
        purchaseFailed = false
        defer { purchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    purchaseFailed = true
                    return false
                }
                await transaction.finish()
                await refreshEntitlement()
                return adsRemoved
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            purchaseFailed = true
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlement()
    }

    private func setAdsRemoved(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: Self.cacheKey)
        if adsRemoved != value { adsRemoved = value }
    }
}
