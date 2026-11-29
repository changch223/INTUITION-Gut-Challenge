//
//  PurchaseManager.swift
//  BoomOrBonus
//
//  StoreKit 2 purchases: one non-consumable (「去除廣告」, remove ads) and three coin packs
//  (consumables).
//  Owning remove-ads turns off the interstitial (before the result sheet) and the banners
//  (shop / result) for good. The rewarded ad on the fail sheet is the player's own choice and
//  stays available.
//
//  The entitlement is verified from StoreKit at launch and mirrored into UserDefaults, so the ad
//  managers can check it synchronously (`adsRemovedCached`) before the first verification of a
//  session finishes, and so a verified purchase keeps working offline.
//
//  Coin packs credit the persistent wallet (`CoinWallet`) on a verified purchase: coins now
//  carry over between runs, and the active run mirrors the wallet balance (see CoinWallet.swift).
//

import StoreKit
import SwiftUI

@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    /// App Store Connect product ID of the remove-ads non-consumable (price is set there: ¥500).
    static let removeAdsID = "intuition.removeads"
    private static let cacheKey = "iap.removeAds"

    /// A coin pack: a consumable whose coins land in the wallet on a verified purchase.
    struct CoinPack: Identifiable {
        let productID: String
        let coins: Int
        var id: String { productID }
    }

    /// The packs on sale, cheapest first. The coin amounts are fixed here; the prices live in
    /// App Store Connect (set when the products are created there) and are read back through
    /// `Product.displayPrice`, never hard-coded.
    static let coinPacks: [CoinPack] = [
        CoinPack(productID: "intuition.coins.100", coins: 100),
        CoinPack(productID: "intuition.coins.550", coins: 550),
        CoinPack(productID: "intuition.coins.1200", coins: 1200),
    ]
    /// Transaction ids whose coins were already credited, so a purchase handled by both
    /// `buyCoinPack` and the `Transaction.updates` listener is never credited twice.
    private static let creditedKey = "iap.creditedCoinTransactions"

    /// True once the remove-ads purchase is owned. Starts from the cache; StoreKit verification corrects it.
    @Published private(set) var adsRemoved: Bool
    @Published private(set) var product: Product?
    @Published private(set) var coinProducts: [Product] = []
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
                // A coin pack finished outside `buyCoinPack` (ask-to-buy approval, a purchase
                // completed while the app was away) is credited here; the id log keeps a
                // purchase that both paths see from being credited twice.
                self?.creditCoinPackIfNeeded(transaction)
                await transaction.finish()
                await self?.refreshEntitlement()
            }
        }
        Task { await loadProducts() }
        Task { await refreshEntitlement() }
    }

    func loadProducts() async {
        let ids = [Self.removeAdsID] + Self.coinPacks.map(\.productID)
        let products = (try? await Product.products(for: ids)) ?? []
        product = products.first { $0.id == Self.removeAdsID }
        coinProducts = Self.coinPacks.compactMap { pack in products.first { $0.id == pack.productID } }
    }

    /// The loaded StoreKit product for a pack: nil until the products arrive, and nil while the
    /// product does not exist in App Store Connect yet (its button then stays disabled).
    func coinProduct(_ pack: CoinPack) -> Product? {
        coinProducts.first { $0.id == pack.productID }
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

    /// True when the pack's coins were credited to the wallet. A cancel or a pending
    /// (ask-to-buy) approval is not a failure; a pending purchase is credited later, when it
    /// arrives through `Transaction.updates`.
    func buyCoinPack(_ pack: CoinPack) async -> Bool {
        guard let product = coinProduct(pack) else { purchaseFailed = true; return false }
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
                creditCoinPackIfNeeded(transaction)
                await transaction.finish()
                return true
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

    /// Credits a verified coin-pack transaction exactly once, whichever path delivered it.
    private func creditCoinPackIfNeeded(_ transaction: Transaction) {
        guard let pack = Self.coinPacks.first(where: { $0.productID == transaction.productID }),
              transaction.revocationDate == nil else { return }
        var credited = UserDefaults.standard.stringArray(forKey: Self.creditedKey) ?? []
        let id = String(transaction.id)
        guard !credited.contains(id) else { return }
        credited.append(id)
        if credited.count > 50 { credited.removeFirst(credited.count - 50) }
        UserDefaults.standard.set(credited, forKey: Self.creditedKey)
        CoinWallet.shared.credit(pack.coins)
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
