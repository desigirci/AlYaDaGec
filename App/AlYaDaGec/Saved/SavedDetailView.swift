import SwiftUI
import AlYaDaGecCore

struct SavedDetailView: View {
    let item: SavedItem

    var body: some View {
        List {
            Section {
                HStack {
                    Spacer()
                    Text(item.decisionValue == .buy ? "BUY" : "PASS")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundStyle(item.decisionValue == .buy ? .green : .red)
                    Spacer()
                }
            }
            Section("Product") {
                row("Name", item.name ?? "—")
                row("Barcode", item.barcode ?? "—")
                row("Platform", item.platformValue.displayName)
                row("Saved", item.createdAt.formatted(date: .abbreviated, time: .shortened))
            }
            Section("Inputs") {
                row("Buy price", MoneyFormat.currency(item.buyPrice))
                row("Sell price", MoneyFormat.currency(item.sellPrice))
                row("Shipping", MoneyFormat.currency(item.shipping))
                row("Quantity", "\(item.quantity)")
                row("Purchase tax used", MoneyFormat.percent(item.taxRateUsed))
                row("GST/HST registered", item.gstRegisteredUsed ? "Yes" : "No")
            }
            Section("Result") {
                row("Net profit / item", MoneyFormat.currency(item.netProfit))
                row("Margin", MoneyFormat.percent(item.margin))
                row("ROI", MoneyFormat.percent(item.roi))
                row("Total profit", MoneyFormat.currency(item.totalProfit))
            }
        }
        .navigationTitle(item.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title) { Text(value).monospacedDigit() }
    }
}
