//
//  ConsentManager.swift
//  BoomOrBonus
//
//  Google UMP consent (a certified CMP is required in the EEA, UK and Switzerland).
//  Ads are started and loaded only once `canRequestAds` is true. Gameplay never waits for this: any failure
//  (no network, no message configured, form error) leaves the game running without ads loaded. While consent is
//  unavailable `failed` is true (the fail sheet's ad button says the ad cannot be loaded), and the update is retried
//  whenever the app becomes active again, at most once per `retryInterval`.
//  Order at launch: the UMP form where the law asks for one (EEA, UK, Switzerland), then Apple's App Tracking
//  Transparency alert, then the ads SDK. No ad is requested while the ATT status is undetermined; after any answer,
//  "do not allow" included, ads load (without the IDFA when not allowed). If iOS could not show the alert, it is asked
//  again when the app becomes active.
//  The message itself (GDPR) is configured in the AdMob console, not here.
//  Debug only: `-umpEEA` makes the simulator look like it is in the EEA and resets the stored consent.
//

import AppTrackingTransparency
import Foundation
import GoogleMobileAds
import Observation
import UIKit
import UserMessagingPlatform

/// What ConsentManager needs from UMP, as a protocol so tests can drive it with a fake.
@MainActor
protocol ConsentBackend: AnyObject {
    var canRequestAds: Bool { get }
    var privacyOptionsRequired: Bool { get }
    func requestUpdate(completion: @escaping (Error?) -> Void)
    func presentFormIfRequired(completion: @escaping (Error?) -> Void)
    func presentPrivacyOptions(completion: @escaping (Error?) -> Void)
}

@MainActor
final class UMPBackend: ConsentBackend {
    private var firstRequest = true

    var canRequestAds: Bool { UMPConsentInformation.sharedInstance.canRequestAds }
    var privacyOptionsRequired: Bool {
        UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus == .required
    }

    func requestUpdate(completion: @escaping (Error?) -> Void) {
        let params = UMPRequestParameters()
        params.tagForUnderAgeOfConsent = false
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-umpEEA") {
            if firstRequest { UMPConsentInformation.sharedInstance.reset() }
            let debug = UMPDebugSettings()
            debug.geography = .EEA                 // simulators are debug devices automatically
            params.debugSettings = debug
        }
        #endif
        firstRequest = false
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: params) { error in
            Task { @MainActor in completion(error) }
        }
    }

    func presentFormIfRequired(completion: @escaping (Error?) -> Void) {
        UMPConsentForm.loadAndPresentIfRequired(from: UIApplication.topViewController) { error in
            Task { @MainActor in completion(error) }
        }
    }

    func presentPrivacyOptions(completion: @escaping (Error?) -> Void) {
        UMPConsentForm.presentPrivacyOptionsForm(from: UIApplication.topViewController) { error in
            Task { @MainActor in completion(error) }
        }
    }
}

/// What ConsentManager needs from App Tracking Transparency, as a protocol so tests can drive it with a fake.
@MainActor
protocol TrackingBackend: AnyObject {
    /// The player has not answered the system alert yet.
    var undetermined: Bool { get }
    /// Shows the system alert. `undetermined` may still be true afterwards when iOS could not show it.
    func request(completion: @escaping () -> Void)
}

@MainActor
final class ATTBackend: TrackingBackend {
    var undetermined: Bool { ATTrackingManager.trackingAuthorizationStatus == .notDetermined }

    func request(completion: @escaping () -> Void) {
        Task { @MainActor in
            // iOS shows the alert only while the app is active, and drops it while the UMP form is still closing.
            try? await Task.sleep(nanoseconds: 600_000_000)
            for _ in 0..<20 where UIApplication.shared.applicationState != .active {
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            if UIApplication.shared.applicationState == .active {
                _ = await ATTrackingManager.requestTrackingAuthorization()
            }
            completion()
        }
    }
}

@Observable
@MainActor
final class ConsentManager {
    static let shared = ConsentManager()

    /// Ads may be requested (the SDK is started and the managers load).
    private(set) var canRequestAds = false
    /// The rules sheet shows 「隱私設定」 only when the user has to be able to change their choice.
    private(set) var privacyOptionsRequired = false
    /// The consent check finished (or could not run) and ads still may not be requested.
    private(set) var failed = false

    @ObservationIgnored private let backend: ConsentBackend
    @ObservationIgnored private let tracking: TrackingBackend
    @ObservationIgnored private let enabled: Bool
    @ObservationIgnored private let retryInterval: TimeInterval
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let startAds: () -> Void
    @ObservationIgnored private var started = false
    @ObservationIgnored private var adsStarted = false
    /// A consent update, the UMP form or the ATT alert is running.
    @ObservationIgnored private var inFlight = false
    /// The first consent update came back, so the ATT alert may be shown (the UMP form goes first).
    @ObservationIgnored private var updateFinished = false
    @ObservationIgnored private var lastAttempt = Date.distantPast
    @ObservationIgnored private var observers: [() -> Void] = []

    init(backend: ConsentBackend? = nil,
         tracking: TrackingBackend? = nil,
         enabled: Bool = !AdConfig.suppressed,
         retryInterval: TimeInterval = 30,
         now: @escaping () -> Date = { Date() },
         startAds: (() -> Void)? = nil) {
        self.backend = backend ?? UMPBackend()
        self.tracking = tracking ?? ATTBackend()
        self.enabled = enabled
        self.retryInterval = retryInterval
        self.now = now
        self.startAds = startAds ?? {
            MobileAds.shared.start(completionHandler: nil)
            RewardedAdManager.shared.load()
            InterstitialAdManager.shared.load()
        }
    }

    /// The ad managers listen: their published state depends on consent (`failed`, `canRequestAds`).
    func observe(_ change: @escaping () -> Void) { observers.append(change) }

    /// Called once, when the game screen first appears. Does nothing when ads are suppressed (tests, -noAds, -seed).
    func start() {
        guard enabled, !started else { return }
        started = true
        // A previous session may already have gathered both answers: start at once, and refresh below.
        if adsAllowed { openAds() }
        runUpdate()
    }

    /// The app became active again: an ATT alert that iOS could not show is asked again at once, and a consent check
    /// that failed (offline at launch...) is tried again, throttled.
    func appBecameActive() {
        guard enabled, started, !inFlight else { return }
        if updateFinished, backend.canRequestAds, tracking.undetermined {
            inFlight = true
            askTracking()
            return
        }
        guard !canRequestAds, now().timeIntervalSince(lastAttempt) >= retryInterval else { return }
        runUpdate()
    }

    /// The rules sheet's 「隱私設定」.
    func presentPrivacyOptions() {
        guard privacyOptionsRequired else { return }
        backend.presentPrivacyOptions { [weak self] error in
            if let error { NSLog("UMP privacy options failed: \(error.localizedDescription)") }
            self?.refresh()
        }
    }

    private func runUpdate() {
        guard !inFlight else { return }
        inFlight = true
        lastAttempt = now()
        backend.requestUpdate { [weak self] error in
            guard let self else { return }
            if let error {
                NSLog("UMP consent info update failed: \(error.localizedDescription)")
                self.finishUpdate()
                return
            }
            self.backend.presentFormIfRequired { [weak self] error in
                if let error { NSLog("UMP form failed: \(error.localizedDescription)") }
                self?.finishUpdate()
            }
        }
    }

    private func finishUpdate() {
        updateFinished = true
        askTracking()
    }

    /// Runs with `inFlight` set, and clears it.
    private func askTracking() {
        guard tracking.undetermined else {
            inFlight = false
            refresh()
            return
        }
        tracking.request { [weak self] in
            self?.inFlight = false
            self?.refresh()
        }
    }

    private var adsAllowed: Bool { backend.canRequestAds && !tracking.undetermined }

    private func refresh() {
        privacyOptionsRequired = backend.privacyOptionsRequired
        if adsAllowed { openAds() }
        failed = !adsAllowed
        observers.forEach { $0() }
    }

    private func openAds() {
        canRequestAds = true
        failed = false
        guard !adsStarted else { return }
        adsStarted = true
        startAds()
    }
}
