import Foundation

// Small snapshot the app writes and the widget reads, via the shared App Group container.
struct WidgetSnapshot: Codable {
    var date: String
    var kcalTarget: Int
    var kcalFood: Int
    var proteinNow: Int
    var proteinTarget: Int
    var workoutName: String        // e.g. "Push" or "Rest day"
    var nextExercise: String       // next unfinished exercise, or ""
    var nextExerciseMeta: String   // e.g. "3 × 6–10 · Chest"
    var updated: Date
    var restEndDate: Date? = nil   // when set & in the future, a rest timer is running

    var kcalLeft: Int { kcalTarget - kcalFood }
}

enum SharedStore {
    static let appGroup = "group.com.caliper.shared"
    static let filename = "widget-snapshot.json"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent(filename)
    }
    static func write(_ snap: WidgetSnapshot) {
        guard let url = containerURL, let data = try? JSONEncoder().encode(snap) else { return }
        try? data.write(to: url)
    }
    static func read() -> WidgetSnapshot? {
        guard let url = containerURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
