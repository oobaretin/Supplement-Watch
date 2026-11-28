import Foundation

public struct OpenFDAClient: Sendable {
    public static let defaultBaseURL = URL(string: "https://api.fda.gov")!

    public var baseURL: URL
    public var session: URLSession
    /// openFDA free tier: include an API key for higher rate limits (optional).
    public var apiKey: String?

    public init(
        baseURL: URL = OpenFDAClient.defaultBaseURL,
        session: URLSession = .shared,
        apiKey: String? = nil
    ) {
        self.baseURL = baseURL
        self.session = session
        self.apiKey = apiKey
    }

    /// Fetches recent enforcement records from one or more endpoints (default: food + drug).
    public func fetchRecentEnforcement(
        endpoints: [OpenFDAEndpoint] = [.foodEnforcement, .drugEnforcement],
        limitPerEndpoint: Int = 100,
        daysBack: Int = 90
    ) async throws -> [FDAEnforcementRecord] {
        let since = Calendar.current.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
        let sinceString = OpenFDAClient.formatReportDate(since)

        var all: [FDAEnforcementRecord] = []
        for endpoint in endpoints {
            let records = try await fetchEnforcement(
                endpoint: endpoint,
                limit: limitPerEndpoint,
                reportDateSince: sinceString
            )
            all.append(contentsOf: records)
        }
        return all
    }

  public func fetchEnforcement(
        endpoint: OpenFDAEndpoint,
        limit: Int = 100,
        reportDateSince: String? = nil,
        searchQuery: String? = nil
    ) async throws -> [FDAEnforcementRecord] {
        var components = URLComponents(
            url: baseURL.appendingPathComponent("\(endpoint.rawValue).json"),
            resolvingAgainstBaseURL: false
        )!

        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: String(min(max(limit, 1), 1000))),
        ]

        if let apiKey, !apiKey.isEmpty {
            queryItems.append(URLQueryItem(name: "api_key", value: apiKey))
        }

        var searchParts: [String] = []
        if let reportDateSince {
            searchParts.append("report_date:[\(reportDateSince)+TO+99991231]")
        }
        if let searchQuery, !searchQuery.isEmpty {
            searchParts.append(searchQuery)
        }
        if !searchParts.isEmpty {
            queryItems.append(URLQueryItem(name: "search", value: searchParts.joined(separator: "+AND+")))
        }

        components.queryItems = queryItems

        guard let url = components.url else {
            throw OpenFDAError.invalidURL
        }

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError
            where error.code == .notConnectedToInternet || error.code == .networkConnectionLost
        {
            throw OpenFDAError.offline
        }
        guard let http = response as? HTTPURLResponse else {
            throw OpenFDAError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw OpenFDAError.httpStatus(http.statusCode, body: String(data: data, encoding: .utf8))
        }

        let decoded = try JSONDecoder().decode(OpenFDAEnforcementResponse.self, from: data)
        return decoded.results.map { $0.toRecord(endpoint: endpoint) }
    }

    public static func formatReportDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: date)
    }
}

public enum OpenFDAError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case offline
    case httpStatus(Int, body: String?)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not build openFDA request URL."
        case .invalidResponse:
            return "Invalid response from openFDA."
        case .offline:
            return "You're offline. Connect to refresh FDA data. Your last saved results stay on this device."
        case .httpStatus(let code, let body):
            if let body, !body.isEmpty {
                return "openFDA returned HTTP \(code): \(body.prefix(200))"
            }
            return "openFDA returned HTTP \(code)."
        }
    }
}

// MARK: - Decoding

private struct OpenFDAEnforcementResponse: Decodable {
    let results: [OpenFDAEnforcementResult]
}

private struct OpenFDAEnforcementResult: Decodable {
    let recall_number: String?
    let product_description: String?
    let recalling_firm: String?
    let reason_for_recall: String?
    let classification: String?
    let status: String?
    let report_date: String?
    let distribution_pattern: String?
    let voluntary_mandated: String?

    func toRecord(endpoint: OpenFDAEndpoint) -> FDAEnforcementRecord {
        let stableId = [recall_number, product_description, report_date, recalling_firm]
            .compactMap { $0 }
            .joined(separator: "|")
        let id = stableId.isEmpty ? UUID().uuidString : stableId
        return FDAEnforcementRecord(
            id: id,
            recallNumber: recall_number,
            productDescription: product_description,
            recallingFirm: recalling_firm,
            reasonForRecall: reason_for_recall,
            classification: classification,
            status: status,
            reportDate: report_date,
            distributionPattern: distribution_pattern,
            voluntaryMandated: voluntary_mandated,
            sourceEndpoint: endpoint
        )
    }
}