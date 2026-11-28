import Foundation

public enum InputLimits {
    public static let maxBrandLength = 200
    public static let maxProductNameLength = 200
    public static let maxBarcodeLength = 32
}

public enum InputValidation {
    public static func normalizedShelfFields(brand: String, productName: String) -> (brand: String, productName: String)? {
        let b = String(brand.trimmingCharacters(in: .whitespacesAndNewlines).prefix(InputLimits.maxBrandLength))
        let p = String(productName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(InputLimits.maxProductNameLength))
        guard !b.isEmpty || !p.isEmpty else { return nil }
        return (b, p)
    }

    public static func normalizedBarcode(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let capped = String(trimmed.prefix(InputLimits.maxBarcodeLength))
        let allowed = CharacterSet.alphanumerics
        guard capped.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        return capped
    }
}