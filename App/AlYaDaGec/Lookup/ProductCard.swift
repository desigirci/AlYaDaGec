import SwiftUI
import AlYaDaGecCore

/// Lookup result under the barcode field: photo, title, price hint, or a short message.
struct ProductCard: View {
    let vm: CalculateViewModel

    var body: some View {
        switch vm.lookupState {
        case .idle:
            EmptyView()
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text("Looking up product…").foregroundStyle(.secondary)
            }
        case .done:
            if let product = vm.foundProduct {
                HStack(alignment: .top, spacing: 12) {
                    AsyncImage(url: product.imageURL) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        Image(systemName: "shippingbox")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 56, height: 56)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(product.title).font(.subheadline.weight(.semibold)).lineLimit(3)
                        if let brand = product.brand {
                            Text(brand).font(.caption).foregroundStyle(.secondary)
                        }
                        if let hint = vm.lookupHint {
                            Text(hint).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("productCard")
            } else if let message = vm.lookupMessage {
                Label(message, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
