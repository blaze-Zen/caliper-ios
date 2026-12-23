import Foundation
import UIKit

// MARK: - Open Food Facts (no key required) — barcode lookup + branded-food text search
enum OpenFoodFacts {
    // Map one product's per-100g nutriments to the app's internal keys.
    private static func parseNutriments(_ n: [String: Any]) -> [String: Double] {
        func v(_ keys: [String]) -> Double {
            for k in keys { if let d = (n[k] as? Double) ?? Double("\(n[k] ?? "")") { return d } }
            return 0
        }
        return [
            "kcal": v(["energy-kcal_100g"]),
            "p": v(["proteins_100g"]), "c": v(["carbohydrates_100g"]), "f": v(["fat_100g"]),
            "fiber": v(["fiber_100g"]), "sugar": v(["sugars_100g"]), "satfat": v(["saturated-fat_100g"]),
            "sodium": v(["sodium_100g"]) * 1000, "potas": v(["potassium_100g"]) * 1000,
            "calcium": v(["calcium_100g"]) * 1000, "iron": v(["iron_100g"]) * 1000,
            "mag": v(["magnesium_100g"]) * 1000, "vitc": v(["vitamin-c_100g"]) * 1000,
            "vitd": v(["vitamin-d_100g"]) * 1_000_000, "vita": v(["vitamin-a_100g"]) * 1_000_000,
            "b12": v(["vitamin-b12_100g"]) * 1_000_000
        ]
    }

    static func lookup(_ barcode: String) async -> FoodDef? {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(barcode).json?fields=product_name,nutriments") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Caliper/1.0 (personal nutrition tracker)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = json["status"] as? Int, status == 1,
              let product = json["product"] as? [String: Any],
              let n = product["nutriments"] as? [String: Any] else { return nil }
        let name = (product["product_name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "Item \(barcode.suffix(4))"
        return FoodDef(id: "off_\(barcode)", n: name, cat: "Scanned", unit: "g", grams: 100, vals: parseNutriments(n))
    }

    /// Text search of branded/packaged products (per-100g). No key required.
    static func search(_ query: String) async -> [FoodDef] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2, let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://world.openfoodfacts.org/cgi/search.pl?search_terms=\(enc)&search_simple=1&action=process&json=1&page_size=20&fields=code,product_name,brands,nutriments") else { return [] }
        var req = URLRequest(url: url); req.timeoutInterval = 9
        req.setValue("Caliper/1.0 (personal nutrition tracker)", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let products = json["products"] as? [[String: Any]] else { return [] }
        var out: [FoodDef] = []
        for p in products {
            guard let n = p["nutriments"] as? [String: Any] else { continue }
            let vals = parseNutriments(n)
            guard (vals["kcal"] ?? 0) > 0 else { continue }
            let pname = (p["product_name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? ""
            guard !pname.isEmpty else { continue }
            let brand = (p["brands"] as? String)?.split(separator: ",").first.map(String.init) ?? ""
            let code = (p["code"] as? String) ?? UUID().uuidString
            let name = brand.isEmpty ? pname : "\(pname) · \(brand)"
            out.append(FoodDef(id: "off_\(code)", n: name, cat: "Branded", unit: "g", grams: 100, vals: vals))
        }
        return out
    }
}

// MARK: - USDA FoodData Central — authoritative per-100g nutrition by food name
// Free API key from fdc.nal.usda.gov/api-key-signup (DEMO_KEY works but is heavily rate-limited).
// Used to price AI-identified items from a verified database instead of trusting the model's macro math.
enum FDC {
    static var hasKey: Bool { !(UserDefaults.standard.string(forKey: "FDCKey") ?? "").isEmpty }
    static var apiKey: String {
        let k = UserDefaults.standard.string(forKey: "FDCKey") ?? ""
        return k.isEmpty ? "DEMO_KEY" : k
    }
    // FDC nutrientNumber → the app's internal nutrient keys. Values are per 100 g.
    private static let map: [String: String] = [
        "208": "kcal", "203": "p", "205": "c", "204": "f", "291": "fiber", "269": "sugar", "606": "satfat",
        "307": "sodium", "306": "potas", "301": "calcium", "303": "iron", "304": "mag",
        "401": "vitc", "328": "vitd", "320": "vita", "418": "b12"
    ]
    /// Best-match per-100g nutrients for a food name, in the app's keys, or nil if nothing usable.
    static func lookup(_ name: String) async -> [String: Double]? {
        guard var comp = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search") else { return nil }
        comp.queryItems = [
            .init(name: "query", value: name),
            .init(name: "pageSize", value: "1"),
            .init(name: "dataType", value: "Foundation,SR Legacy,Survey (FNDDS)"),
            .init(name: "api_key", value: apiKey)
        ]
        guard let url = comp.url,
              let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let foods = json["foods"] as? [[String: Any]],
              let nutr = foods.first?["foodNutrients"] as? [[String: Any]] else { return nil }
        var out: [String: Double] = [:]
        for n in nutr {
            let num = (n["nutrientNumber"] as? String) ?? "\(n["nutrientNumber"] ?? "")"
            guard let key = map[num] else { continue }
            out[key] = (n["value"] as? Double) ?? Double("\(n["value"] ?? "")") ?? 0
        }
        return out["kcal"] == nil && out["p"] == nil ? nil : out
    }

    /// Text search of USDA's generic/whole foods (per-100g). Needs a key (DEMO_KEY is heavily rate-limited).
    static func search(_ query: String) async -> [FoodDef] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2, var comp = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search") else { return [] }
        comp.queryItems = [
            .init(name: "query", value: q),
            .init(name: "pageSize", value: "25"),
            .init(name: "dataType", value: "Foundation,SR Legacy,Survey (FNDDS)"),
            .init(name: "api_key", value: apiKey)
        ]
        guard let url = comp.url,
              let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let foods = json["foods"] as? [[String: Any]] else { return [] }
        var out: [FoodDef] = []
        for food in foods {
            guard let nutr = food["foodNutrients"] as? [[String: Any]] else { continue }
            var vals: [String: Double] = [:]
            for n in nutr {
                let num = (n["nutrientNumber"] as? String) ?? "\(n["nutrientNumber"] ?? "")"
                guard let key = map[num] else { continue }
                vals[key] = (n["value"] as? Double) ?? Double("\(n["value"] ?? "")") ?? 0
            }
            guard (vals["kcal"] ?? 0) > 0 || (vals["p"] ?? 0) > 0 else { continue }
            let desc = ((food["description"] as? String) ?? "").capitalized
            guard !desc.isEmpty else { continue }
            let fid = "fdc_\(food["fdcId"].map { "\($0)" } ?? UUID().uuidString)"
            out.append(FoodDef(id: fid, n: desc, cat: "USDA", unit: "g", grams: 100, vals: vals))
        }
        return out
    }
}

// One food the photo AI found, resolved to a per-100g basis so its weight can be edited and
// totals recomputed. `per100` comes from USDA when available, else is derived from the AI's own estimate.
struct ResolvedItem: Identifiable, Hashable {
    var id = UUID()
    var name: String
    var grams: Double
    var per100: [String: Double]
    var source: String   // "USDA" or "AI"
}

// MARK: - AI photo → macros + micros
// Sends the meal photo to a vision model (Anthropic Claude by default, or Google Gemini/Gemma) and
// parses a per-item + total estimate of calories, macros, fiber and the full micronutrient profile.
// The key is the user's own (set in-app under You → Food photo AI, or Info.plist AIVisionAPIKey).
// Only the chosen photo is sent — no other app data. For a shipped product, proxy through your own
// server instead of embedding a key, so the key never lives on-device.
enum FoodPhotoAI {
    enum AIError: LocalizedError {
        case noKey, badResponse, api(String), retryable(String)
        var errorDescription: String? {
            switch self {
            case .noKey: return "No API key set. Add one in You → Food photo AI."
            case .badResponse: return "The model's reply couldn't be read."
            case .api(let m): return m
            case .retryable(let m): return "The model is busy right now — tried a few times. Tap to retry, or switch providers. (\(m))"
            }
        }
    }
    struct Item { var food: String; var grams: Double; var kcal: Double; var p: Double; var c: Double; var f: Double }
    struct Result {
        var name: String
        var kcal: Double; var p: Double; var c: Double; var f: Double; var fiber: Double
        var micros: [String: Double]  // keyed to the app's micro ids (sugar, sodium, iron, …)
        var hidden: [String]          // assumed hidden ingredients (oils, sauces)
        var confidence: String        // high | medium | low
        var note: String              // portion/prep assumptions
        var items: [Item]
    }

    // "anthropic" (default), "google", or "openrouter"
    static var provider: String {
        let p = UserDefaults.standard.string(forKey: "AIVisionProvider") ?? ""
        return p.isEmpty ? "anthropic" : p
    }
    static var anthropicKey: String {
        if let k = UserDefaults.standard.string(forKey: "AIVisionAPIKey"), !k.isEmpty { return k }
        return (Bundle.main.object(forInfoDictionaryKey: "AIVisionAPIKey") as? String) ?? ""
    }
    static var googleKey: String { UserDefaults.standard.string(forKey: "AIVisionGoogleKey") ?? "" }
    static var anthropicModel: String {
        if let m = UserDefaults.standard.string(forKey: "AIVisionModel"), !m.isEmpty { return m }
        let info = (Bundle.main.object(forInfoDictionaryKey: "AIVisionModel") as? String) ?? ""
        return info.isEmpty ? "claude-opus-5-5" : info
    }
    static var googleModel: String {
        let m = UserDefaults.standard.string(forKey: "AIVisionGoogleModel") ?? ""
        return m.isEmpty ? "gemini-3.8-flash" : m
    }
    static var openRouterKey: String { UserDefaults.standard.string(forKey: "AIVisionOpenRouterKey") ?? "" }
    static var openRouterModel: String {
        let m = UserDefaults.standard.string(forKey: "AIVisionOpenRouterModel") ?? ""
        return m.isEmpty ? "google/gemma-4-31b-it:free" : m
    }

    private static let systemPrompt = """
    You are a precise nutrition-estimation engine inside a food-logging app. You are given one photo of \
    food and must estimate the nutrition of the FULL portion visible. Judge quantity from visual cues — \
    plate and bowl size, utensils, hands, packaging, standard serving sizes. Account for every distinct \
    food and any visible oil, sauce, or dressing. Prefer realistic, specific numbers over round guesses. \
    Cooked weights unless the food is clearly raw. Estimate micronutrients from typical composition of the \
    foods you identify. If the image is not food, say so in the name and return zeros.
    """

    private static let jsonPrompt = """
    Identify the food in this photo and estimate the weight of each distinct item for the full portion shown.
    Respond with ONLY minified JSON — no prose, no markdown, no code fences — exactly this shape:
    {"name":"short dish or meal name","items":[{"food":"specific food name, e.g. grilled chicken breast","grams":0,"kcal":0,"protein_g":0,"carbs_g":0,"fat_g":0}],"kcal":0,"protein_g":0,"carbs_g":0,"fat_g":0,"fiber_g":0,"micros":{"sugar_g":0,"satfat_g":0,"sodium_mg":0,"potassium_mg":0,"calcium_mg":0,"iron_mg":0,"magnesium_mg":0,"vitc_mg":0,"vitd_mcg":0,"vita_mcg":0,"b12_mcg":0},"hidden_ingredients":["e.g. 1 tbsp cooking oil"],"confidence":"high","assumptions":"one short sentence on portion/prep assumptions"}
    Rules: numbers only (no units inside numbers). "grams" is each item's cooked edible weight — judge it from plate/bowl \
    size, utensils, and standard servings; this is the most important field, so be realistic. Give each item a specific, \
    searchable food name. Energy in kcal; protein/carbs/fat/fiber/sugar/satfat in grams; sodium/potassium/calcium/iron/magnesium/vitc \
    in milligrams; vitd/vita/b12 in micrograms. Top-level kcal/protein_g/carbs_g/fat_g MUST equal the sum of the items. \
    List any likely-but-unseen ingredients (cooking oil, butter, sauce) in hidden_ingredients and include them in the totals. \
    confidence is "high", "medium", or "low". Always return your best single estimate even if unsure.
    """

    static func estimate(image: UIImage) async throws -> Result {
        // Larger, higher-quality image → better recognition than the old 420px thumbnail.
        let prepped = downscale(image, maxDim: 1024)
        guard let jpeg = prepped.jpegData(compressionQuality: 0.75) else { throw AIError.badResponse }
        let b64 = jpeg.base64EncodedString()
        // Auto-retry transient provider errors (429 rate-limit, 503 overload, etc.) with backoff.
        var lastError: Error = AIError.badResponse
        for attempt in 0..<3 {
            do { return try parse(try await rawCall(b64: b64)) }
            catch let e as AIError {
                if case .retryable = e, attempt < 2 {
                    lastError = e
                    try? await Task.sleep(nanoseconds: UInt64(attempt + 1) * 1_500_000_000)
                    continue
                }
                throw e
            }
        }
        throw lastError
    }

    private static func rawCall(b64: String) async throws -> String {
        switch provider {
        case "google":     return try await callGoogle(b64: b64)
        case "openrouter": return try await callOpenRouter(b64: b64)
        default:           return try await callAnthropic(b64: b64)
        }
    }

    // MARK: Anthropic
    private static func callAnthropic(b64: String) async throws -> String {
        let key = anthropicKey
        guard !key.isEmpty else { throw AIError.noKey }
        let body: [String: Any] = [
            "model": anthropicModel,
            "max_tokens": 1200,
            "system": systemPrompt,
            "messages": [[
                "role": "user",
                "content": [
                    ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": b64]],
                    ["type": "text", "text": jsonPrompt]
                ]
            ]]
        ]
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"; req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(key, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw apiError(data, status) }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let text = content.compactMap({ $0["text"] as? String }).first else { throw AIError.badResponse }
        return text
    }

    // MARK: Google (Gemini / Gemma) — free-tier key from aistudio.google.com
    private static func callGoogle(b64: String) async throws -> String {
        let key = googleKey
        guard !key.isEmpty else { throw AIError.noKey }
        // System prompt folded into the text part for broad Gemini + Gemma compatibility.
        let combined = systemPrompt + "\n\n" + jsonPrompt
        let body: [String: Any] = [
            "contents": [[
                "parts": [
                    ["inline_data": ["mime_type": "image/jpeg", "data": b64]],
                    ["text": combined]
                ]
            ]],
            "generationConfig": ["temperature": 0.2, "maxOutputTokens": 1200]
        ]
        let urlStr = "https://generativelanguage.googleapis.com/v1beta/models/\(googleModel):generateContent"
        guard let url = URL(string: urlStr) else { throw AIError.badResponse }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"; req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(key, forHTTPHeaderField: "x-goog-api-key")   // key via header, never the URL
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw apiError(data, status) }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let cands = json["candidates"] as? [[String: Any]],
              let content = cands.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else { throw AIError.badResponse }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIError.badResponse }
        return text
    }

    // MARK: OpenRouter (OpenAI-compatible) — free vision models via openrouter.ai
    private static func callOpenRouter(b64: String) async throws -> String {
        let key = openRouterKey
        guard !key.isEmpty else { throw AIError.noKey }
        let body: [String: Any] = [
            "model": openRouterModel,
            "max_tokens": 1200,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": [
                    ["type": "text", "text": jsonPrompt],
                    ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(b64)"]]
                ]]
            ]
        ]
        var req = URLRequest(url: URL(string: "https://openrouter.ai/api/v1/chat/completions")!)
        req.httpMethod = "POST"; req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue("Caliper", forHTTPHeaderField: "X-Title")   // generic app name, no personal data

        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw apiError(data, status) }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let msg = choices.first?["message"] as? [String: Any],
              let text = msg["content"] as? String, !text.isEmpty else { throw AIError.badResponse }
        return text
    }

    private static func apiError(_ data: Data, _ status: Int) -> AIError {
        let msg: String
        if let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let e = j["error"] as? [String: Any], let m = e["message"] as? String {
            msg = "API \(status): \(m)"
        } else { msg = "API returned status \(status)." }
        // Transient: rate limit / overload / gateway — worth an automatic retry.
        let transient: Set<Int> = [408, 409, 425, 429, 500, 502, 503, 504, 529]
        return transient.contains(status) ? .retryable(msg) : .api(msg)
    }

    // MARK: parse (shared by both providers)
    private static func d(_ o: [String: Any], _ k: String) -> Double { (o[k] as? Double) ?? Double("\(o[k] ?? "0")") ?? 0 }

    private static func parse(_ text: String) throws -> Result {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end,
              let obj = try? JSONSerialization.jsonObject(with: Data(text[start...end].utf8)) as? [String: Any]
        else { throw AIError.badResponse }

        let items: [Item] = (obj["items"] as? [[String: Any]] ?? []).map {
            Item(food: ($0["food"] as? String) ?? "Item", grams: d($0, "grams"),
                 kcal: d($0, "kcal"), p: d($0, "protein_g"), c: d($0, "carbs_g"), f: d($0, "fat_g"))
        }
        let hidden = (obj["hidden_ingredients"] as? [String])?.filter { !$0.isEmpty } ?? []
        let fiber = d(obj, "fiber_g")
        let m = obj["micros"] as? [String: Any] ?? [:]
        let micros: [String: Double] = [
            "fiber": fiber,
            "sugar": d(m, "sugar_g"), "satfat": d(m, "satfat_g"),
            "sodium": d(m, "sodium_mg"), "potas": d(m, "potassium_mg"),
            "calcium": d(m, "calcium_mg"), "iron": d(m, "iron_mg"), "mag": d(m, "magnesium_mg"),
            "vitc": d(m, "vitc_mg"), "vitd": d(m, "vitd_mcg"), "vita": d(m, "vita_mcg"), "b12": d(m, "b12_mcg")
        ]
        return Result(
            name: (obj["name"] as? String) ?? "Meal",
            kcal: d(obj, "kcal"), p: d(obj, "protein_g"), c: d(obj, "carbs_g"), f: d(obj, "fat_g"),
            fiber: fiber, micros: micros, hidden: hidden,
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
