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
//  Coins are deliberately not sold: they buy blessings, so selling them would sell wins and make the
//  shared daily deck unfair (docs/redesign/05-gut-score.md, section 4).
//

import StoreKit
import SwiftUI

/// What the offer says when a tap did not lead to a purchase.
enum PurchaseNotice: Equatable {
    case storeUnreachable, purchaseFailed, pending, nothingToRestore

    var text: String {
        switch self {
        case .storeUnreachable: return String(localized: "現在連不上 App Store，請稍後再試。")
        case .purchaseFailed: return String(localized: "購買沒有完成，請稍後再試。")
        case .pending: return String(localized: "已送出購買請求，等待核准。")
        case .nothingToRestore: return String(localized: "這個 Apple 帳號沒有可以恢復的購買。")
        }
    }
}

@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    /// App Store Connect product ID of the remove-ads non-consumable (price is set there: ¥500).
    static let removeAdsID = "intuition.removeads"
    private static let cacheKey = "iap.removeAds"

    /// True once the remove-ads purchase is owned. Starts from the cache; StoreKit verification corrects it.
    @Published private(set) var adsRemoved: Bool
    @Published private(set) var product: Product?
    /// A purchase, a restore or a product load is running: the buttons wait.
    @Published private(set) var busy = false
    @Published private(set) var notice: PurchaseNotice?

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
        #if DEBUG
        // Store screenshots: one currency's price would be wrong in the other countries.
        if ProcessInfo.processInfo.arguments.contains("-noPrice") { return }
        #endif
        // A failed load never takes away a product that another load already brought.
        if let loaded = try? await Product.products(for: [Self.removeAdsID]).first { product = loaded }
    }

    /// The offer came on screen: old messages go, and a product that failed to load at launch is tried again.
    func offerAppeared() async {
        notice = nil
        // UI tests and store screenshots (-noAds) run without an App Store: no error line there.
        if product == nil, !busy, !AdConfig.suppressed { await reload() }
    }

    func buyOrReload() async {
        guard !busy else { return }
        if product == nil { await reload() } else { _ = await buyRemoveAds() }
    }

    private func reload() async {
        busy = true
        notice = nil
        await loadProduct()
        if product == nil { notice = .storeUnreachable }
        busy = false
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
        guard let product, !busy else { return false }
        busy = true
        notice = nil
        defer { busy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    notice = .purchaseFailed
                    return false
                }
                await transaction.finish()
                await refreshEntitlement()
                return adsRemoved
            case .pending:
                notice = .pending                    // ask-to-buy: Transaction.updates delivers it once approved
                return false
            case .userCancelled:
                return false
            @unknown default:
                return false
            }
        } catch {
            notice = .purchaseFailed
            return false
        }
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        notice = nil
        defer { busy = false }
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            await refreshEntitlement()
            if !adsRemoved { notice = .storeUnreachable }
            return
        }
        await refreshEntitlement()
        if !adsRemoved { notice = .nothingToRestore }
    }

    private func setAdsRemoved(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: Self.cacheKey)
        if adsRemoved != value { adsRemoved = value }
    }
}
