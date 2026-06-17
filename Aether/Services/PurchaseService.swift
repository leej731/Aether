//
//  PurchaseService.swift
//  Aether
//
//  StoreKit 2 wrapper for the "Aether Absolute." subscription (Section 5).
//  The PaywallModal calls `purchaseAbsolute` after the double-click gesture;
//  on a verified transaction the entitlement is unlocked and the success
//  closure drives the liquid-ripple clearing animation.
//

import Foundation
import StoreKit

@MainActor
public final class PurchaseService: NSObject {
    public static let shared = PurchaseService()

    /// Product identifier configured in App Store Connect.
    public static let absoluteProductID = "app.aether.absolute.yearly"

    @Published public private(set) var tier: SubscriptionTier = .free

    private var product: Product?

    private override init() {
        super.init()
        Task { await loadProducts(); await refreshEntitlements() }
    }

    public func loadProducts() async {
        product = try? await Product.products(for: [Self.absoluteProductID]).first
    }

    /// Initiates the inline Apple Pay / StoreKit purchase sheet.
    public func purchaseAbsolute(completion: @escaping (Bool) -> Void) {
        Task {
            guard let product else {
                await loadProducts()
                completion(false)
                return
            }
            do {
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    if case .verified(let transaction) = verification {
                        tier = .absolute
                        await transaction.finish()
                        completion(true)
                        return
                    }
                    completion(false)
                case .userCancelled, .pending:
                    completion(false)
                @unknown default:
                    completion(false)
                }
            } catch {
                completion(false)
            }
        }
    }

    /// Restore on launch: any active "Absolute" entitlement upgrades the tier.
    public func refreshEntitlements() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.absoluteProductID,
               transaction.revocationDate == nil {
                tier = .absolute
            }
        }
    }
}
