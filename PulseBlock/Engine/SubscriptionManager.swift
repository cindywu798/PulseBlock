import Foundation
import StoreKit

struct FallbackPlanOption: Identifiable {
    let id: String
    let title: LText
    let subtitle: LText
    let priceEn: String
    let priceZh: String
    let badge: LText?
}

@MainActor
final class SubscriptionManager: ObservableObject {
    static let productIds: [String] = [
        "com.cindy.PulseBlock.plus.monthly",
        "com.cindy.PulseBlock.plus.yearly",
        "com.cindy.PulseBlock.plus.lifetime"
    ]

    static let fallbackPlans: [FallbackPlanOption] = [
        FallbackPlanOption(
            id: "com.cindy.PulseBlock.plus.yearly",
            title: LText("Annual Calm", "年度慢屿会员"),
            subtitle: LText("Best value · 7-day free trial", "最划算 · 含 7 天免费体验"),
            priceEn: "$24.99 / yr",
            priceZh: "¥168 / 年",
            badge: LText("SAVE 48%", "省 48%")
        ),
        FallbackPlanOption(
            id: "com.cindy.PulseBlock.plus.monthly",
            title: LText("Monthly Flow", "月度轻享会员"),
            subtitle: LText("Cancel anytime, zero pressure", "随时取消，毫无负担"),
            priceEn: "$3.99 / mo",
            priceZh: "¥28 / 月",
            badge: nil
        ),
        FallbackPlanOption(
            id: "com.cindy.PulseBlock.plus.lifetime",
            title: LText("Lifetime Supporter", "永久买断支持者"),
            subtitle: LText("Pay once, calm forever", "一次支持，永久享有全部更新"),
            priceEn: "$49.99 once",
            priceZh: "¥328 永久",
            badge: LText("ONE-TIME", "一次买断")
        )
    ]

    @Published var products: [Product] = []
    @Published var isPlusActive: Bool = false
    @Published var isLoading: Bool = false
    @Published var statusNote: LText? = nil

    private var updatesTask: Task<Void, Never>? = nil

    init() {
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await Product.products(for: Self.productIds)
            products = fetched.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
    }

    func refreshEntitlements() async {
        var entitled = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if Self.productIds.contains(transaction.productID),
                   transaction.revocationDate == nil {
                    entitled = true
                }
            }
        }
        isPlusActive = entitled
    }

    func purchase(productId: String) async {
        guard let product = products.first(where: { $0.id == productId }) else {
            statusNote = LText(
                "StoreKit products will activate automatically once linked in App Store Connect. All core features stay open for you today!",
                "App Store 内购商品上架后将自动生效；现在您已可无限制体验核心专注与小票功能！"
            )
            return
        }

        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    statusNote = LText(
                        "Welcome to PulseBlock Plus! Thank you for supporting calm indie software.",
                        "欢迎加入慢屿 Plus！感谢你支持独立温柔软件。"
                    )
                } else {
                    statusNote = LText(
                        "Purchase could not be verified yet.",
                        "暂时无法验证此笔购买记录。"
                    )
                }
            case .userCancelled:
                statusNote = nil
            case .pending:
                statusNote = LText(
                    "Purchase is awaiting approval.",
                    "购买正在等待授权确认。"
                )
            @unknown default:
                statusNote = nil
            }
        } catch {
            statusNote = LText(
                "Could not connect to the App Store right now. Please try again shortly.",
                "暂时无法连接 App Store，请稍后再试。"
            )
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if isPlusActive {
                statusNote = LText("Your Plus membership is restored!", "您的慢屿 Plus 权益已恢复！")
            } else {
                statusNote = LText("No active Plus subscription found on this Apple ID.", "当前 Apple ID 下未找到有效会员记录。")
            }
        } catch {
            statusNote = LText("Unable to sync purchases right now.", "暂时无法同步购买记录。")
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in StoreKit.Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }
}
