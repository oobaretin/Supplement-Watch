import Foundation

struct OpenFoodFactsProduct: Equatable {
    let brand: String
    let productName: String
    let barcode: String
}

/// Optional barcode lookup via Open Food Facts (US products when available).
struct OpenFoodFactsClient {
    var baseURL = URL(string: "https://world.openfoodfacts.org/api/v2/product")!

    func fetchProduct(barcode: String) async throws -> OpenFoodFactsProduct? {
        let sanitized = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sanitized.isEmpty else { return nil }

        let url = baseURL.appendingPathComponent("\(sanitized).json")
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            return nil
        }

        let decoded = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
        guard decoded.status == 1, let product = decoded.product else { return nil }

        let brand = product.brands ?? product.brand_owner ?? ""
        let name = product.product_name ?? product.generic_name ?? ""
        guard !brand.isEmpty || !name.isEmpty else { return nil }

        return OpenFoodFactsProduct(brand: brand, productName: name, barcode: sanitized)
    }
}

private struct OpenFoodFactsResponse: Decodable {
    let status: Int
    let product: OpenFoodFactsProductPayload?
}

private struct OpenFoodFactsProductPayload: Decodable {
    let brands: String?
    let brand_owner: String?
    let product_name: String?
    let generic_name: String?
}