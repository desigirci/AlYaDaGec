import SwiftUI
import SwiftData
import AlYaDaGecCore

struct SavedListView: View {
    @Query(sort: \SavedItem.createdAt, order: .reverse) private var items: [SavedItem]
    @Environment(\.modelContext) private var context
    var isPro: Bool = false
    var onNeedPro: () -> Void = {}

    var body: some View {
        Group {
            if items.isEmpty {
                ContentUnavailableView("No saved items",
                                       systemImage: "tray",
                                       description: Text("Items you save from the calculator appear here."))
            } else {
                List {
                    if !isPro {
                        Text("\(items.count) of \(SaveLimitPolicy.freeLimit) free saves used")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(items) { item in
                        NavigationLink(value: item) { SavedRow(item: item) }
                    }
                    .onDelete { offsets in
                        for i in offsets { context.delete(items[i]) }
                        try? context.save()
                    }
                }
            }
        }
        .navigationDestination(for: SavedItem.self) { SavedDetailView(item: $0) }
        .toolbar {
            if !items.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    if isPro {
                        ShareLink(item: CSVFile(text: CSVExporter.export(items.map(\.record))),
                                  preview: SharePreview("buy-or-pass-export.csv")) {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                        }
                    } else {
                        Button { onNeedPro() } label: {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
        }
    }
}

private struct SavedRow: View {
    let item: SavedItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayName).font(.headline).lineLimit(1)
                Text(item.createdAt, format: .dateTime.month().day().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(MoneyFormat.currency(item.netProfit))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(item.netProfit < 0 ? .red : .primary)
                Text(item.decisionValue == .buy ? "BUY" : "PASS")
                    .font(.caption.bold())
                    .foregroundStyle(item.decisionValue == .buy ? .green : .red)
            }
        }
    }
}
