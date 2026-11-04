import SwiftUI
import WebKit
import AlYaDaGecCore

/// Shows a marketplace search inside the app. The page is only displayed, never read;
/// the user types the price they see into the bar at the bottom.
struct PriceCheckSheet: View {
    let check: PriceCheck
    let url: URL
    let onUsePrice: (Decimal) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var priceText = ""
    @State private var isLoading = true
    @FocusState private var priceFocused: Bool

    private var price: Decimal? {
        guard let p = DecimalParser.parse(priceText), p > 0 else { return nil }
        return p
    }

    var body: some View {
        NavigationStack {
            WebPage(url: url, isLoading: $isLoading)
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    if isLoading { ProgressView().padding(.top, 12) }
                }
                .safeAreaInset(edge: .bottom) { priceBar }
                .navigationTitle(check == .amazonCA ? "Amazon.ca" : "eBay sold")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                }
        }
    }

    private var priceBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(check == .ebaySold ? "Type a typical sold price you see"
                                    : "Type the price you see for this item")
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Text("$").foregroundStyle(.secondary)
                    TextField("Sell price", text: $priceText)
                        .keyboardType(.decimalPad)
                        .focused($priceFocused)
                        .accessibilityIdentifier("priceCheckField")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

                Button("Use this price") {
                    guard let price else { return }
                    onUsePrice(price)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(price == nil)
            }
        }
        .padding()
        .background(.bar)
    }
}

/// Minimal WKWebView wrapper that reports loading.
private struct WebPage: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()   // nothing from these pages stays on the phone
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.allowsBackForwardNavigationGestures = true
        view.load(URLRequest(url: url))
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(isLoading: $isLoading) }

    final class Coordinator: NSObject, WKNavigationDelegate {
        @Binding var isLoading: Bool
        init(isLoading: Binding<Bool>) { _isLoading = isLoading }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { isLoading = true }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { isLoading = false }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { isLoading = false }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            isLoading = false
        }
    }
}

extension PriceCheck: @retroactive Identifiable {
    public var id: String { rawValue }
}
