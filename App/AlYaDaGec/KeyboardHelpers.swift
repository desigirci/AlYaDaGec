import UIKit

/// Number pads have no Return key, so screens offer a Done button that calls this.
@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
