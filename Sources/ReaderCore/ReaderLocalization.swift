import Foundation

/// Shared by native controls, core errors and SwiftUI's dynamic text.
/// Book contents and persisted enum raw values are never translated here.
public enum ReaderLocalization {
    public static func text(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
    }

    public static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: Locale.current, arguments: arguments)
    }
}
