/// Free users can keep up to 15 saved items; Pro is unlimited.
public enum SaveLimitPolicy {
    public static let freeLimit = 15

    public static func canSave(existingCount: Int, isPro: Bool) -> Bool {
        isPro || existingCount < freeLimit
    }
}
