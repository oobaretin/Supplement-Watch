import Foundation
import SupplementWatchCore

struct WorkerRegistrationClient {
    var session: URLSession = .shared

    func register(
        baseURL: URL,
        deviceToken: String,
        supplements: [SupplementItem]
    ) async throws {
        let url = baseURL.appendingPathComponent("v1/register")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let secret = WorkerConfig.registrationSecret, !secret.isEmpty {
            request.setValue("Bearer \(secret)", forHTTPHeaderField: "Authorization")
        }

        let payload = RegisterPayload(
            deviceToken: deviceToken,
            supplements: supplements.map {
                WorkerSupplement(id: $0.id.uuidString, brand: $0.brand, productName: $0.productName)
            }
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw WorkerRegistrationError.httpFailed(body)
        }
    }
}

private struct RegisterPayload: Encodable {
    let deviceToken: String
    let supplements: [WorkerSupplement]
}

struct WorkerSupplement: Encodable {
    let id: String
    let brand: String
    let productName: String
}

enum WorkerRegistrationError: LocalizedError {
    case invalidBaseURL
    case httpFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Set a valid Worker base URL in Settings."
        case .httpFailed(let body):
            return body.isEmpty ? "Worker registration failed." : "Worker registration failed: \(body.prefix(160))"
        }
    }
}