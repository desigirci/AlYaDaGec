import SwiftUI
import AlYaDaGecCore

struct SettingsView: View {
    @Bindable var model: SettingsModel
    var isPro: Bool
    var onNeedPro: () -> Void
    @State private var resetToken = 0

    var body: some View {
        Form {
            Section {
                Picker("Province", selection: $model.settings.province) {
                    ForEach(Province.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                Toggle("I'm registered for GST/HST", isOn: $model.settings.gstRegistered)
            } header: {
                Text("Where you buy")
            } footer: {
                Text(model.settings.gstRegistered
                     ? "Only non-recoverable tax (e.g. PST) is added to your cost."
                     : "The full sales tax you pay at checkout is added to your cost.")
                + Text(" Current rate: \(MoneyFormat.percent(model.settings.purchaseTaxRate)).")
            }

            Section {
                ValidatedField(title: "Minimum ROI", suffix: "%",
                               initial: model.settings.minROI * 100) { value in
                    model.updateThresholds(minROI: value / 100, minProfit: model.settings.minProfit) == nil
                }
                ValidatedField(title: "Minimum profit", prefix: "$",
                               initial: model.settings.minProfit) { value in
                    model.updateThresholds(minROI: model.settings.minROI, minProfit: value) == nil
                }
            } header: {
                Text("BUY when both are met")
            }

            ForEach(Platform.allCases, id: \.self) { platform in
                feeSection(platform)
            }

            Section {
                Button("Reset fees to defaults", role: .destructive) {
                    model.resetFees()
                    resetToken += 1
                }
            }
        }
        // Rebuild fields after a reset so they show the defaults again.
        .id(resetToken)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
            }
        }
    }

    @ViewBuilder
    private func feeSection(_ platform: Platform) -> some View {
        let fee = model.settings.fee(for: platform)
        let commissionLocked = !isPro
        let fixedLocked = !isPro && platform != .amazonCA
        Section {
            ValidatedField(title: "Commission", suffix: "%", initial: fee.commissionRate * 100,
                           locked: commissionLocked, onLockedTap: onNeedPro) { value in
                save(platform, commission: value / 100, fixed: model.settings.fee(for: platform).fixedFee)
            }
            ValidatedField(title: platform == .amazonCA ? "Fixed fee (FBA) per item" : "Fixed fee per item",
                           prefix: "$", initial: fee.fixedFee,
                           locked: fixedLocked, onLockedTap: onNeedPro) { value in
                save(platform, commission: model.settings.fee(for: platform).commissionRate, fixed: value)
            }
        } header: {
            Text(platform.displayName)
        } footer: {
            if platform == .amazonCA {
                Text("Get your item's FBA fee from Amazon's Revenue Calculator.")
            }
        }
    }

    private func save(_ platform: Platform, commission: Decimal, fixed: Decimal) -> Bool {
        model.updateFee(PlatformFee(commissionRate: commission, fixedFee: fixed), for: platform, isPro: isPro) == nil
    }
}

/// A number field that saves when editing ends (focus leaves or Done is tapped).
/// An empty or invalid entry shows a red border and is not saved; the saved value comes back on the next edit.
private struct ValidatedField: View {
    let title: String
    var prefix: String = ""
    var suffix: String = ""
    let initial: Decimal
    var locked = false
    var onLockedTap: () -> Void = {}
    let commit: (Decimal) -> Bool

    @State private var text = ""
    @State private var invalid = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            if locked {
                Button {
                    onLockedTap()
                } label: {
                    HStack(spacing: 4) {
                        Text(prefix + plain(initial) + suffix).foregroundStyle(.secondary)
                        Image(systemName: "lock.fill").foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(title), locked. Upgrade to Pro to edit.")
            } else {
                if !prefix.isEmpty { Text(prefix).foregroundStyle(.secondary) }
                TextField("0", text: $text)
                    .focused($focused)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 90)
                    .padding(4)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(invalid ? Color.red : .clear, lineWidth: 1.5))
                    .onChange(of: text) { _, newValue in
                        // Feedback only while typing; nothing is saved yet.
                        invalid = DecimalParser.parse(newValue) == nil
                    }
                    .onChange(of: focused) { _, isFocused in
                        if isFocused {
                            if invalid { text = plain(initial); invalid = false }
                        } else {
                            finishEditing()
                        }
                    }
                    .onSubmit(finishEditing)
                if !suffix.isEmpty { Text(suffix).foregroundStyle(.secondary) }
            }
        }
        .onAppear { text = plain(initial) }
    }

    private func finishEditing() {
        guard DecimalParser.parse(text) != nil else { invalid = true; return }
        if let value = DecimalParser.editedValue(text, from: initial) {
            invalid = !commit(value)
        } else {
            invalid = false
        }
    }

    /// Dollar amounts always show cents ("0.40"); percentages show only the digits they need ("13.6").
    private func plain(_ value: Decimal) -> String {
        if prefix == "$" {
            return MoneyFormat.currency(value).replacingOccurrences(of: "$", with: "")
        }
        return NSDecimalNumber(decimal: MoneyFormat.rounded(value, scale: 3)).stringValue
    }
}
