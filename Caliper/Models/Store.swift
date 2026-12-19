import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class Store: ObservableObject {
    @Published var state: AppState
    @Published var viewDate = Date()

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("caliper.json")
    }()

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let s = try? JSONDecoder().decode(AppState.self, from: data) {
            state = s
        } else {
            state = AppState()          // seeded with the user's defaults
        }
        maybeAutoAdapt()
        publishWidget()
    }

    func save() {
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: fileURL) }
        publishWidget()
    }

    // MARK: convenience
    func key(_ d: Date) -> String { Clock.key(d) }

    // No food logged, no workouts, and at most the single seed weigh-in → treat as a brand-new install.
    var isFreshInstall: Bool { state.log.isEmpty && state.workoutLog.isEmpty && state.weights.count <= 1 }

    func addFood(_ e: FoodEntry, on date: Date) {
        state.log[key(date), default: []].append(e); save()
    }
    func updateFood(_ e: FoodEntry, on date: Date) {
        let k = key(date)
        if let i = state.log[k]?.firstIndex(where: { $0.id == e.id }) { state.log[k]?[i] = e; save() }
    }
    func deleteFood(_ id: UUID, on date: Date) {
        let k = key(date)
        state.log[k]?.removeAll { $0.id == id }
        if state.log[k]?.isEmpty == true { state.log[k] = nil }
        save()
    }
    // Re-log a previously logged food as a fresh entry (drop the old photo blob).
    func quickAdd(_ template: FoodEntry, on date: Date, meal: Meal? = nil) {
        var e = template
        e.id = UUID()
        e.photoData = nil
        e.meal = (meal ?? Meal.now()).rawValue
        addFood(e, on: date)
    }
    // Copy every entry from the most recent logged day into `date`. Returns how many were copied.
    @discardableResult
    func copyPreviousDay(to date: Date) -> Int {
        let k = key(date)
        guard let prev = Engine.previousLoggedDay(state, before: k),
              let entries = state.log[prev], !entries.isEmpty else { return 0 }
        let copies = entries.map { src -> FoodEntry in var e = src; e.id = UUID(); return e }
        state.log[k, default: []].append(contentsOf: copies)
        save()
        return copies.count
    }
    func logWeight(kg: Double, bf: Double?) {
        let k = Clock.today()
        state.weights.removeAll { $0.date == k }
        state.weights.append(Weighin(date: k, kg: kg, bf: bf))
        state.profile.weightKg = kg
        if let bf { state.profile.bodyFatPct = bf }
        save()
    }
    // Merge a list of weigh-ins (kg) by date: existing dates are updated, new dates added.
    @discardableResult
    func importWeights(_ rows: [(date: String, kg: Double)]) -> Int {
        var added = 0
        for r in rows where r.kg > 0 {
            if let i = state.weights.firstIndex(where: { $0.date == r.date }) {
                state.weights[i].kg = r.kg
            } else {
                state.weights.append(Weighin(date: r.date, kg: r.kg, bf: nil)); added += 1
            }
        }
        state.weights.sort { $0.date < $1.date }
        if let last = state.weights.last { state.profile.weightKg = last.kg }
        save()
        return added
    }
    // Parse a "DateTime,Weight[,...]" CSV (e.g. a scale-app export) and merge it in. Returns (added, parsed).
    func importWeightCSV(_ text: String, unitIsKg: Bool) -> (added: Int, parsed: Int) {
        var rows: [(date: String, kg: Double)] = []
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.replacingOccurrences(of: "\"", with: "").trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            let cols = line.split(separator: ",", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            guard cols.count >= 2 else { continue }
            if cols[0].lowercased().contains("date") { continue }      // header row
            let date = String(cols[0].prefix(10))
            guard date.count == 10, date.contains("-"), let w = Double(cols[1]), w > 0 else { continue }
            rows.append((date, unitIsKg ? w : w / Engine.LB_PER_KG))
        }
        let added = importWeights(rows)
        return (added, rows.count)
    }
    func logSet(exId: String, index: Int, weightLb: Double, reps: Int) {
        let k = key(viewDate)
        var day = state.workoutLog[k] ?? WorkoutDay(dayName: Engine.dayPlan(state, viewDate)?.name ?? "", entries: [:])
        var sets = day.entries[exId] ?? []
        while sets.count <= index { sets.append(WorkoutSet(w: weightLb, reps: reps)) }
        sets[index] = WorkoutSet(w: weightLb, reps: reps)
        day.entries[exId] = sets
        state.workoutLog[k] = day
        save()
    }

    // MARK: weekly auto-adapt (same rule as web)
    func maybeAutoAdapt() {
        guard state.autoAdapt else { return }
        let last = state.lastAdaptAt
        guard Clock.days(last, Clock.today()) >= 7 else { return }
        let m = Engine.maintenance(state); guard m.ok else { return }
        var kcal = m.kcal + Engine.goalAdjPerDay(state)
        let floor = max(Engine.bmr(state).rounded(), 1200)
        kcal = max(kcal, floor)
        let prev = state.targets.kcal
        kcal = max(prev - 250, min(prev + 250, kcal)); kcal = max(kcal, floor)
        if abs(kcal - prev) >= 20 { state.targets.kcal = kcal.rounded(); state.targets.source = "auto"; state.targets.setAt = Clock.today() }
        state.lastAdaptAt = Clock.today()
        save()
    }

    // MARK: widget snapshot
    func publishWidget() {
        let today = Clock.today()
        let t = Engine.dayTotals(state, today)
        let mt = Engine.macroTargets(state)
        let plan = Engine.dayPlan(state, Date())
        var nextName = "", nextMeta = ""
        if let plan, plan.type == "train" {
            let done = state.workoutLog[today]?.entries ?? [:]
            if let nextEx = plan.ex.first(where: { (done[$0.exId]?.count ?? 0) < $0.sets }) {
                nextName = Engine.exName(state, nextEx.exId)
                let rr = Engine.repRange(nextEx.exId)
                nextMeta = "\(nextEx.sets) × \(rr.0)–\(rr.1) · \(Seed.exercise(nextEx.exId)?.muscle ?? "")"
            } else { nextName = "All done ✓" }
        }
        let snap = WidgetSnapshot(
            date: today, kcalTarget: Int(mt.kcal), kcalFood: Int(t.kcal.rounded()),
            proteinNow: Int(t.p.rounded()), proteinTarget: Int(mt.protein),
            workoutName: plan?.name ?? "Rest day", nextExercise: nextName, nextExerciseMeta: nextMeta,
            updated: Date())
        SharedStore.write(snap)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func resetAll() { state = AppState(); save() }

    // MARK: program
    func saveProgram(_ p: [ProgramDay]) { state.program = p.sorted { $0.dow < $1.dow }; save() }
    func resetProgram() { state.program = nil; save() }

    // MARK: first-run onboarding
    // Stores stats + goal and seeds an initial energy/macro target from the formula (MacroFactor-style first estimate).
    func applyOnboarding(sex: String, age: Int, heightCm: Double, weightKg: Double, bodyFat: Double?,
                         activity: Double, goalType: String, goalWeightKg: Double, ratePerWeekKg: Double,
                         protein: Double, carb: Double, fat: Double) {
        state.profile.sex = sex
        state.profile.ageManual = age; state.profile.dob = nil
        state.profile.heightCm = heightCm
        state.profile.weightKg = weightKg
        state.profile.bodyFatPct = bodyFat
        state.profile.activity = activity
        state.goal.type = goalType
        state.goal.goalWeightKg = goalWeightKg
        state.goal.ratePerWeekKg = ratePerWeekKg
        state.weights = [Weighin(date: Clock.today(), kg: weightKg, bf: bodyFat)]
        let maint = Engine.formulaMaint(state)
        let kcal = max(Engine.bmr(state), maint + ratePerWeekKg * Engine.KCAL_PER_KG / 7)
        state.targets.kcal = kcal.rounded()
        state.targets.mode = "ratio"
        state.targets.ratios = ["p": protein, "c": carb, "f": fat]
        state.targets.source = "formula"
        state.targets.setAt = Clock.today()
        state.lastAdaptAt = Clock.today()
        save()
    }
}
