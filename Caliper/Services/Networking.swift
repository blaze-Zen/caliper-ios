import Foundation
import UIKit

// MARK: - Open Food Facts barcode lookup (no key required)
enum OpenFoodFacts {
    static func lookup(_ barcode: String) async -> FoodDef? {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(barcode).json?fields=product_name,nutriments") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Caliper/1.0 (personal nutrition tracker)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = json["status"] as? Int, status == 1,
              let product = json["product"] as? [String: Any],
              let n = product["nutriments"] as? [String: Any] else { return nil }

        func v(_ keys: [String]) -> Double {
            for k in keys { if let d = (n[k] as? Double) ?? Double("\(n[k] ?? "")") { return d } }
            return 0
        }
        let name = (product["product_name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "Item \(barcode.suffix(4))"
        // Open Food Facts nutriments are per 100 g by default.
        let vals: [String: Double] = [
            "kcal": v(["energy-kcal_100g"]),
            "p": v(["proteins_100g"]), "c": v(["carbohydrates_100g"]), "f": v(["fat_100g"]),
            "fiber": v(["fiber_100g"]), "sugar": v(["sugars_100g"]), "satfat": v(["saturated-fat_100g"]),
            "sodium": v(["sodium_100g"]) * 1000, "potas": v(["potassium_100g"]) * 1000,
            "calcium": v(["calcium_100g"]) * 1000, "iron": v(["iron_100g"]) * 1000,
            "mag": v(["magnesium_100g"]) * 1000, "vitc": v(["vitamin-c_100g"]) * 1000,
            "vitd": v(["vitamin-d_100g"]) * 1_000_000, "vita": v(["vitamin-a_100g"]) * 1_000_000,
            "b12": v(["vitamin-b12_100g"]) * 1_000_000
        ]
        return FoodDef(id: "off_\(barcode)", n: name, cat: "Scanned", unit: "g", grams: 100, vals: vals)
    }
}

// MARK: - AI photo → macros
// Sends the meal photo to a vision model and parses a macro estimate.
// Default implementation targets the Anthropic Messages API. Set your key in Info.plist (AIVisionAPIKey)
// or Settings. For production, proxy this through your own server instead of shipping a key in the app.
enum FoodPhotoAI {
    enum AIError: Error { case noKey, badResponse }
    struct Result { var name: String; var kcal: Double; var p: Double; var c: Double; var f: Double; var fiber: Double }

    static var apiKey: String {
        if let k = UserDefaults.standard.string(forKey: "AIVisionAPIKey"), !k.isEmpty { return k }
        return (Bundle.main.object(forInfoDictionaryKey: "AIVisionAPIKey") as? String) ?? ""
    }
    // Set AIVisionModel in Info.plist to pin a specific current model id.
    static var model: String {
        let m = (Bundle.main.object(forInfoDictionaryKey: "AIVisionModel") as? String) ?? ""
        return m.isEmpty ? "claude-sonnet-4-5" : m
    }

    static func estimate(image: UIImage) async throws -> Result {
        let key = apiKey
        guard !key.isEmpty else { throw AIError.noKey }
        guard let jpeg = image.jpegData(compressionQuality: 0.6) else { throw AIError.badResponse }
        let b64 = jpeg.base64EncodedString()

        let prompt = """
        Estimate the nutrition of the food in this photo. Respond with ONLY compact JSON, no prose:
        {"name": string, "kcal": number, "protein_g": number, "carbs_g": number, "fat_g": number, "fiber_g": number}
        Estimate a single typical portion shown. If unsure, give your best estimate.
        """
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 300,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": b64]],
                    ["type": "text", "text": prompt]
                ]
            ]]
        ]
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let text = content.first?["text"] as? String else { throw AIError.badResponse }

        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") else { throw AIError.badResponse }
        let jsonStr = String(text[start...end])
        guard let obj = try? JSONSerialization.jsonObject(with: Data(jsonStr.utf8)) as? [String: Any] else { throw AIError.badResponse }
        func d(_ k: String) -> Double { (obj[k] as? Double) ?? Double("\(obj[k] ?? "0")") ?? 0 }
        return Result(name: (obj["name"] as? String) ?? "Meal",
                      kcal: d("kcal"), p: d("protein_g"), c: d("carbs_g"), f: d("fat_g"), fiber: d("fiber_g"))
    }
}
