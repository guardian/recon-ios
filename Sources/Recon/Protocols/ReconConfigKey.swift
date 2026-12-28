/// A key into a remote config store: its raw backend name, a default value,
/// and the type its values are expected to parse as.
public protocol ReconConfigKey: Sendable {
    var rawKey: String { get }
    var defaultValue: ReconConfigValue { get }
    var expectedType: ReconConfigValueType { get }
}

extension ReconConfigKey where Self: RawRepresentable, RawValue == String {
    public var rawKey: String { rawValue }
}

// MARK: - camelCase name

extension ReconConfigKey {
    /// The camelCase in-code name for the snake_case `rawKey`.
    var caseName: String {
        let parts = rawKey.split(separator: "_")
        guard let first = parts.first else { return "" }
        return parts.dropFirst().reduce(String(first)) { $0 + $1.prefix(1).uppercased() + $1.dropFirst() }
    }
}
