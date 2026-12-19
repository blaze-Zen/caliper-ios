import Foundation

// MARK: - Nutrient keys (mirrors the web app)
enum Nutrient {
    static let micros: [(k: String, label: String, unit: String, target: Double?, max: Double?)] = [
        ("fiber","Fiber","g",38,nil), ("sugar","Sugar","g",nil,60), ("satfat","Sat. fat","g",nil,30),
        ("sodium","Sodium","mg",nil,2300), ("potas","Potassium","mg",3400,nil), ("calcium","Calcium","mg",1000,2500),
        ("iron","Iron","mg",8,45), ("mag","Magnesium","mg",400,nil), ("vitc","Vitamin C","mg",90,2000),
        ("vitd","Vitamin D","mcg",15,100), ("vita","Vitamin A","mcg",900,3000), ("b12","Vitamin B12","mcg",2.4,nil)
    ]
    static let microKeys = micros.map { $0.k }
}

// MARK: - Meals
enum Meal: String, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack
    var id: String { rawValue }
    var label: String {
        switch self {
        case .breakfast: return "Breakfast"
        case .lunch: return "Lunch"
        case .dinner: return "Dinner"
        case .snack: return "Snacks"
        }
    }
    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "takeoutbag.and.cup.and.straw.fill"
        }
    }
    /// Sensible default bucket for the current time of day.
    static func now(_ date: Date = Date()) -> Meal {
        let h = Calendar.current.component(.hour, from: date)
        switch h {
        case 4..<11: return .breakfast
        case 11..<16: return .lunch
        case 16..<22: return .dinner
        default: return .snack
        }
    }
    static func from(_ raw: String?) -> Meal {
        guard let raw, let m = Meal(rawValue: raw) else { return .snack }
        return m
    }
}

// MARK: - Stored model
struct FoodEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var kcal: Double
    var p: Double, c: Double, f: Double
    var micros: [String: Double] = [:]
    var qtyLabel: String = ""
    var photoData: Data? = nil          // downscaled JPEG
    var meal: String? = nil             // Meal.rawValue — optional for backward-compatible decode
    var aiEstimated: Bool? = nil        // true when macros/micros came from the photo AI
}

struct Weighin: Codable, Hashable { var date: String; var kg: Double; var bf: Double? }

struct WorkoutSet: Codable, Hashable { var w: Double; var reps: Int }   // w stored in lb
struct WorkoutDay: Codable, Hashable { var dayName: String; var entries: [String: [WorkoutSet]]; var gym: String? = nil }

// A training location with its own program and (via gym-tagged logs) its own weights/progression.
struct Gym: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var program: [ProgramDay]
}

struct Profile: Codable {
    var sex: String = "male"
    var dob: String? = "2009-06-16"
    var ageManual: Int? = nil
    var heightCm: Double = 180
    var weightKg: Double = 162.5 / 2.20462
    var bodyFatPct: Double? = 13
    var units: String = "imperial"       // "imperial" | "metric"
    var activity: Double = 1.5
    var createdAt: String = Clock.today()
}

struct Goal: Codable {
    var type: String = "gain"            // lose | maintain | gain
    var goalWeightKg: Double = 175 / 2.20462
    var ratePerWeekKg: Double = 0.5 / 2.20462
}

struct Targets: Codable {
    var kcal: Double = 2922
    var mode: String = "ratio"           // ratio | fixed
    var ratios: [String: Double] = ["p": 25, "c": 45, "f": 30]
    var fixed: [String: Double]? = nil
    var source: String = "initial"
    var setAt: String = Clock.today()
}

struct Settings: Codable { var restCompound: Int = 150; var restIso: Int = 90 }

struct AppState: Codable {
    var profile = Profile()
    var goal = Goal()
    var targets = Targets()
    var microTargets: [String: Double] = Nutrient.micros.reduce(into: [:]) { acc, m in
        if let t = m.target { acc[m.k] = t }; if let mx = m.max { acc[m.k + "_max"] = mx }
    }
    var waterTarget: Double = 3300
    var water: [String: Double] = [:]
    var autoAdapt = true
    var lastAdaptAt: String = Clock.today()
    var customFoods: [FoodDef] = []
    var barcodes: [String: String] = [:]     // code -> food id
    var swaps: [String: String] = [:]        // exId -> alt name
    var log: [String: [FoodEntry]] = [:]     // yyyy-MM-dd -> entries
    var weights: [Weighin] = [Weighin(date: Clock.today(), kg: 162.5 / 2.20462, bf: 13)]
    var workoutLog: [String: WorkoutDay] = [:]
    var settings = Settings()
    var program: [ProgramDay]? = nil         // legacy single program; superseded by gyms when present
    var gyms: [Gym]? = nil                   // multiple training locations
    var activeGym: String? = nil             // id of the gym in use
    var creatineDays: [String]? = nil        // day keys on which creatine was taken
}

// MARK: - Reference data types
struct FoodDef: Codable, Identifiable, Hashable {
    var id: String
    var n: String
    var cat: String
    var unit: String        // "g" per-100g, "ea" per-piece
    var grams: Double       // grams per piece / default serving
    var vals: [String: Double]  // kcal,p,c,f + micro keys, per 100g (g) or per piece (ea)
}

struct ExerciseDef: Identifiable, Hashable {
    var id: String
    var n: String
    var kind: String        // compound | isolation
    var muscle: String
    var alts: [String]
    var equipment: String = "Machine"
    var cue: String = ""            // one-line execution cue
    var tips: [String] = []         // 2–3 coaching points
}

struct ProgramExercise: Hashable, Codable { var exId: String; var sets: Int; var startLb: Double }
struct ProgramDay: Hashable, Codable { var dow: Int; var name: String; var type: String; var ex: [ProgramExercise] }

// MARK: - Date helper
enum Clock {
    static let fmt: DateFormatter = {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }
    static func today() -> String { key(Date()) }
    static func date(_ s: String) -> Date { fmt.date(from: s) ?? Date() }
    static func addDays(_ d: Date, _ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: d)! }
    static func days(_ a: String, _ b: String) -> Int {
        Calendar.current.dateComponents([.day], from: date(a), to: date(b)).day ?? 0
    }
}
