import Foundation

/// Release Worker endpoints live in build settings (`INFOPLIST_KEY_*`), not in source.
enum WorkerConfig {
    static var baseURLString: String {
        (Bundle.main.object(forInfoDictionaryKey: "WorkerBaseURL") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static var registrationSecret: String? {
        let raw = Bundle.main.object(forInfoDictionaryKey: "WorkerRegistrationSecret") as? String ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}