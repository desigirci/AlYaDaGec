import SwiftUI
import AlYaDaGecCore

struct CalculateView: View {
    @Bindable var vm: CalculateViewModel
    var onScan: (() -> Void)?
    var onSave: (() -> Void)?
    @State private var openCheck: PriceCheck?

    var body: some View {
        Form {
            Section {
                ResultCard(result: vm.result)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Product") {
                HStack {
                    TextField("Barcode", text: $vm.barcode)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("barcodeField")
                    if !vm.barcode.trimmingCharacters(in: .whitespaces).isEmpty && vm.lookupState != .loading {
                        Button("Look up") {
                            hideKeyboard()
                            Task { await vm.lookUp() }
                        }
                        .buttonStyle(.borderless)
                    }
                    if let onScan {
                        Button(action: onScan) {
                            Label("Scan", systemImage: "barcode.viewfinder")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                ProductCard(vm: vm)
                TextField("Name (optional)", text: $vm.name)
                    .accessibilityIdentifier("nameField")
                HStack(spacing: 12) {
                    ForEach(PriceCheck.allCases, id: \.self) { check in
                        Button {
                            hideKeyboard()
                            openCheck = check
                        } label: {
                            Label(check.title, systemImage: check == .amazonCA ? "cart" : "tag")
                                .font(.subheadline)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(vm.priceCheckURL(check) == nil)
                    }
                }
            }

            Section("Prices (CAD)") {
                moneyField("Buy price", text: $vm.buyText, id: "buyField")
                moneyField("Expected sell price", text: $vm.sellText, id: "sellField")
                moneyField("Shipping cost", text: $vm.shippingText, id: "shippingField")
                HStack {
                    Text("Quantity")
                    TextField("1", text: $vm.quantityText)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("quantityField")
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Sell on") {
                Picker("Platform", selection: $vm.platform) {
                    ForEach(Platform.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.menu)
            }

            Section {
                Button {
                    onSave?()
                } label: {
                    Label("Save item", systemImage: "tray.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("saveButton")
                .disabled(vm.result == nil)
                Button("Clear", role: .destructive) { vm.reset() }
                    .frame(maxWidth: .infinity)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $openCheck) { check in
            if let url = vm.priceCheckURL(check) {
                PriceCheckSheet(check: check, url: url) { price in vm.applyPrice(price, from: check) }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
                    .accessibilityIdentifier("keyboardDone")
            }
        }
    }

    private func moneyField(_ title: String, text: Binding<String>, id: String) -> some View {
        HStack {
            Text(title)
            TextField("$0.00", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .accessibilityIdentifier(id)
        }
    }
}
