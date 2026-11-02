import SwiftUI
import AlYaDaGecCore

/// Shows profit, margin, ROI and the BUY / PASS verdict. Dashes until both prices are entered.
struct ResultCard: View {
    let result: CalculationResult?

    var body: some View {
        VStack(spacing: 14) {
            verdict
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                row("Net profit / item", result.map { MoneyFormat.currency($0.netProfit) },
                    color: (result?.isLoss ?? false) ? .red : .primary)
                row("Margin", result.map { MoneyFormat.percent($0.margin) })
                row("ROI", result.map { MoneyFormat.percent($0.roi) })
                if let result, result.quantity > 1 {
                    row("Total (\(result.quantity) items)", MoneyFormat.currency(result.totalProfit),
                        color: result.isLoss ? .red : .primary)
                }
            }
            .font(.body.monospacedDigit())
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var verdict: some View {
        if let result {
            Text(result.decision == .buy ? "BUY" : "PASS")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(result.decision == .buy ? Color.green : Color.red, in: RoundedRectangle(cornerRadius: 12))
        } else {
            Text("Enter buy and sell prices")
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
        }
    }

    private func row(_ title: String, _ value: String?, color: Color = .primary) -> some View {
        GridRow {
            Text(title).foregroundStyle(.secondary)
            Text(value ?? "—")
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}
