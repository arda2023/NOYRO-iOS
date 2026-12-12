import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class PurchaseStore {
    enum PurchaseError: LocalizedError {
        case busy, unavailable, pending, invalidTransaction, unknownResult

        var errorDescription: String? {
            switch self {
            case .busy: "Es läuft bereits eine Store-Anfrage."
            case .unavailable: "Dieses Angebot ist derzeit nicht verfügbar."
            case .pending: "Der Kauf wartet auf Bestätigung."
            case .invalidTransaction: "Der Kauf konnte nicht bestätigt werden."
            case .unknownResult: "Unbekanntes Kaufergebnis."
            }
        }
    }

    enum Offer: String, CaseIterable {
        case monthly, yearly, lifetime
        var id: String { "de.noyro.focus." + rawValue }
        var type: Product.ProductType { self == .lifetime ? .nonConsumable : .autoRenewable }
        var title: String {
            switch self {
            case .monthly: "Monatlich"
            case .yearly: "Jährlich"
            case .lifetime: "Lifetime"
            }
        }
        var period: String {
            switch self {
            case .monthly: "Monat"
            case .yearly: "Jahr"
            case .lifetime: "einmalig"
            }
        }
    }

    private static func known(_ transaction: Transaction) -> Bool {
        Offer.allCases.contains { $0.id == transaction.productID && $0.type == transaction.productType }
    }

    private(set) var isPremium = false
    private(set) var busy = false
    var price: String? { price(for: .lifetime) }
    func price(for offer: Offer) -> String? { catalog[offer]?.displayPrice }
    var available: [Offer] { Offer.allCases.filter { catalog[$0] != nil } }

    private var catalog: [Offer: Product] = [:]
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private var revision = 0

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                guard !Task.isCancelled, let self else { return }
                guard case .verified(let transaction) = result,
                      Self.known(transaction) else { continue }
                // A refund may coexist with a different valid entitlement.
                self.revision += 1
                do {
                    try await self.refreshAccess()
                    await transaction.finish()
                } catch {
                    // Leave undelivered transactions available for a later retry.
                    continue
                }
            }
        }
    }

    deinit { updates?.cancel() }

    func load() async throws {
        try begin()
        defer { busy = false }
        // Keep access independent of catalog availability.
        try await refreshAccess()
        try await fetchCatalog()
    }

    func buy(_ offer: Offer = .lifetime) async throws {
        try begin()
        defer { busy = false }
        try await refreshAccess()
        guard !isPremium else { return }

        if catalog[offer] == nil { try await fetchCatalog() }
        guard let product = catalog[offer] else { throw PurchaseError.unavailable }
        guard !isPremium else { return }
        switch try await product.purchase() {
        case .success(let result):
            let transaction = try result.payloadValue
            guard transaction.productID == offer.id, transaction.productType == offer.type,
                  !transaction.isUpgraded, transaction.revocationDate == nil else {
                throw PurchaseError.invalidTransaction
            }
            revision += 1
            if offer == .lifetime || (transaction.expirationDate ?? .distantPast) > Date.now {
                isPremium = true
            } else {
                try await refreshAccess()
            }
            await transaction.finish()
        case .pending:
            throw PurchaseError.pending
        case .userCancelled:
            return
        @unknown default:
            throw PurchaseError.unknownResult
        }
    }

    func restore() async throws {
        try begin()
        defer { busy = false }
        try await AppStore.sync()
        try await refreshAccess()
    }

    private func begin() throws {
        guard !busy else { throw PurchaseError.busy }
        busy = true
    }

    private func fetchCatalog() async throws {
        let products = try await Product.products(for: Offer.allCases.map(\.id))
        var verified: [Offer: Product] = [:]
        for offer in Offer.allCases {
            guard let product = products.first(where: { $0.id == offer.id && $0.type == offer.type }) else { continue }
            if offer != .lifetime {
                guard let period = product.subscription?.subscriptionPeriod, period.value == 1,
                      period.unit == (offer == .monthly ? .month : .year) else { continue }
            }
            verified[offer] = product
        }
        catalog = verified
        if catalog.isEmpty { throw PurchaseError.unavailable }
    }

    func recheck() async {
        if !busy { try? await refreshAccess() }
    }

    private func refreshAccess() async throws {
        // A concurrent purchase or update invalidates an older snapshot.
        while true {
            let start = revision
            let snapshot = await currentAccess()
            try Task.checkCancellation()
            guard revision == start else { continue }
            isPremium = snapshot.entitled
            if !isPremium, let error = snapshot.error { throw error }
            return
        }
    }

    private func currentAccess() async -> (entitled: Bool, error: Error?) {
        var verificationFailure: Error?
        var entitled = false
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if Self.known(transaction), !transaction.isUpgraded,
                   transaction.revocationDate == nil {
                    if transaction.productType == .nonConsumable ||
                        (transaction.expirationDate ?? .distantPast) > Date.now {
                        entitled = true
                    } else if let status = await transaction.subscriptionStatus,
                              status.state == .inGracePeriod, case .verified = status.renewalInfo {
                        entitled = true
                    }
                }
            case .unverified(_, let error):
                verificationFailure = error
            }
        }
        return (entitled, verificationFailure)
    }
}
