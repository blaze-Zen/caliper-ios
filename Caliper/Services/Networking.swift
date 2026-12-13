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
// Sends the meal photo to Anthropic's vision model and parses a per-item + total macro estimate.
// The key is the user's own (set in-app under You → Food photo AI, or Info.plist AIVisionAPIKey).
// Only the chosen photo is sent — no other app data. For a shipped product, proxy through your own
// server instead of embedding a key, so the key never lives on-device.
enum FoodPhotoAI {
    enum AIError: LocalizedError {
        case noKey, badResponse, api(String)
        var errorDescription: String? {
            switch self {
            case .noKey: return "No API key set."
            case .badResponse: return "The model's reply couldn't be read."
            case .api(let m): return m
            }
        }
    }
    struct Item { var food: String; var qty: String; var kcal: Double; var p: Double; var c: Double; var f: Double }
    struct Result {
        var name: String
        var kcal: Double; var p: Double; var c: Double; var f: Double; var fiber: Double
        var confidence: String       // high | medium | low
        var note: String             // portion/prep assumptions
        var items: [Item]
    }

    static var apiKey: String {
        if let k = UserDefaults.standard.string(forKey: "AIVisionAPIKey"), !k.isEmpty { return k }
        return (Bundle.main.object(forInfoDictionaryKey: "AIVisionAPIKey") as? String) ?? ""
    }
    // Override in You → Food photo AI or Info.plist (AIVisionModel). Defaults to the best vision model.
    static var model: String {
        if let m = UserDefaults.standard.string(forKey: "AIVisionModel"), !m.isEmpty { return m }
        let info = (Bundle.main.object(forInfoDictionaryKey: "AIVisionModel") as? String) ?? ""
        return info.isEmpty ? "claude-opus-5-5" : info
    }

    private static let systemPrompt = """
    You are a precise nutrition-estimation engine inside a food-logging app. You are given one photo of \
    food and must estimate the nutrition of the FULL portion visible. Judge quantity from visual cues — \
    plate and bowl size, utensils, hands, packaging, standard serving sizes. Account for every distinct \
    food and any visible oil, sauce, or dressing. Prefer realistic, specific numbers over round guesses. \
    Cooked weights unless the food is clearly raw. If the image is not food, say so in the name and return zeros.
    """

    static func estimate(image: UIImage) async throws -> Result {
        let key = apiKey
        guard !key.isEmpty else { throw AIError.noKey }
        // Larger, higher-quality image → better recognition than the old 420px thumbnail.
        let prepped = downscale(image, maxDim: 1024)
        guard let jpeg = prepped.jpegData(compressionQuality: 0.75) else { throw AIError.badResponse }
        let b64 = jpeg.base64EncodedString()

        let prompt = """
        Estimate the nutrition of the food in this photo for the full portion shown.
        Respond with ONLY minified JSON — no prose, no markdown, no code fences — exactly this shape:
        {"name":"short dish or meal name","items":[{"food":"item","qty":"approx portion e.g. 1 cup / 150 g / 2 pieces","kcal":0,"protein_g":0,"carbs_g":0,"fat_g":0}],"kcal":0,"protein_g":0,"carbs_g":0,"fat_g":0,"fiber_g":0,"confidence":"high","assumptions":"one short sentence on portion/prep assumptions"}
        Rules: numbers only (no units inside numbers); macros in grams, energy in kcal. The top-level \
        kcal/protein_g/carbs_g/fat_g MUST equal the sum of the items. confidence is "high", "medium", or "low" \
        based on how clearly you can judge the portion. Always return your best single estimate even if unsure.
        """
        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "system": systemPrompt,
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
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            // Surface the real API error so a bad key/model is debuggable in-app.
            if let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let e = j["error"] as? [String: Any], let m = e["message"] as? String {
                throw AIError.api("API \(status): \(m)")
            }
            throw AIError.api("API returned status \(status).")
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let text = content.compactMap({ $0["text"] as? String }).first else { throw AIError.badResponse }

        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end,
              let obj = try? JSONSerialization.jsonObject(with: Data(text[start...end].utf8)) as? [String: Any]
        else { throw AIError.badResponse }

        func d(_ o: [String: Any], _ k: String) -> Double { (o[k] as? Double) ?? Double("\(o[k] ?? "0")") ?? 0 }
        let items: [Item] = (obj["items"] as? [[String: Any]] ?? []).map {
            Item(food: ($0["food"] as? String) ?? "Item", qty: ($0["qty"] as? String) ?? "",
                 kcal: d($0, "kcal"), p: d($0, "protein_g"), c: d($0, "carbs_g"), f: d($0, "fat_g"))
        }
        return Result(
            name: (obj["name"] as? String) ?? "Meal",
            kcal: d(obj, "kcal"), p: d(obj, "protein_g"), c: d(obj, "carbs_g"), f: d(obj, "fat_g"),
            fiber: d(obj, "fiber_g"),
            confidence: (obj["confidence"] as? String) ?? "",
            note: (obj["assumptions"] as? String) ?? "",
            items: items)
    }

    private static func downscale(_ img: UIImage, maxDim: CGFloat) -> UIImage {
        let longest = max(img.size.width, img.size.height)
        guard longest > maxDim else { return img }
        let scale = maxDim / longest
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        return UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
    }
}
