import SwiftUI
import StoreKit
import AlYaDaGecCore

struct PaywallView: View {
    let store: ProStore
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false
    @State private var errorMessage: String?

    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let privacyURL = URL(string: "https://claude.ai/artifact/C85axi8Y3LHG3k54ZAMka7")!

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(.green)
                        Text("Buy or Pass Pro").font(.largeTitle.bold())
                        Text("For resellers who source every week.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)

                    comparison

                    if store.isPro {
                        Label("You're Pro. Thank you!", systemImage: "checkmark.circle.fill")
                            .font(.headline).foregroundStyle(.green)
                    } else if store.products.isEmpty && store.loadFailed {
                        VStack(spacing: 8) {
                            Text("Prices couldn't load. Check your internet connection and try again.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                            Button("Try again") { Task { await store.loadProducts() } }
                                .buttonStyle(.bordered)
                        }
                    } else if store.products.isEmpty {
                        ProgressView("Loading prices…")
                    } else {
                        VStack(spacing: 12) {
                            ForEach(store.products, id: \.id) { product in
                                Button {
                                    Task { await buy(product) }
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(product.displayName).font(.headline)
                                        Text(priceLine(product)).font(.subheadline)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(product.id == "pro.yearly" ? .green : .blue)
                                .disabled(busy)
                            }
                        }
                    }

                    Button("Restore Purchases") {
                        Task {
                            busy = true
                            await store.restore()
                            busy = false
                            if store.isPro { dismiss() }
                        }
                    }
                    .disabled(busy)

                    Text("Subscriptions renew automatically until cancelled in your App Store account settings at least 24 hours before the end of the period.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 20) {
                        Link("Terms of Use", destination: Self.termsURL)
                        Link("Privacy Policy", destination: Self.privacyURL)
                    }
                    .font(.footnote)
                }
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .alert("Purchase failed", isPresented: Binding(get: { errorMessage != nil },
                                                           set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .task { if store.products.isEmpty { await store.loadProducts() } }
        }
    }

    private var comparison: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            GridRow {
                Text("")
                Text("Free").font(.caption.bold()).foregroundStyle(.secondary)
                Text("Pro").font(.caption.bold()).foregroundStyle(.green)
            }
            featureRow("Calculations", free: "Unlimited", pro: "Unlimited")
            featureRow("Saved items", free: "\(SaveLimitPolicy.freeLimit)", pro: "Unlimited")
            featureRow("CSV export", free: "—", pro: "✓")
            featureRow("Custom fees", free: "FBA only", pro: "All")
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }

    private func featureRow(_ title: String, free: String, pro: String) -> some View {
        GridRow {
            Text(title)
            Text(free).foregroundStyle(.secondary)
            Text(pro).bold()
        }
    }

    private func priceLine(_ product: Product) -> String {
        switch product.subscription?.subscriptionPeriod.unit {
        case .year: return "\(product.displayPrice) / year"
        case .month: return "\(product.displayPrice) / month"
        default: return product.displayPrice
        }
    }

    private func buy(_ product: Product) async {
        busy = true
        defer { busy = false }
        switch await store.purchase(product) {
        case .purchased: dismiss()
        case .failed(let message): errorMessage = message
        case .cancelled, .pending: break
        }
    }
}
