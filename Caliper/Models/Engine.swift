import Foundation

// Ported from the verified Caliper web engine. Pure functions over AppState.
enum Engine {
    static let KCAL_PER_KG = 7700.0, LB_PER_KG = 2.20462, CM_PER_IN = 2.54

    // MARK: units
    static func isMetric(_ s: AppState) -> Bool { s.profile.units == "metric" }
    static func wDisp(_ s: AppState, _ kg: Double) -> Double { isMetric(s) ? kg : kg * LB_PER_KG }
    static func wToKg(_ s: AppState, _ v: Double) -> Double { isMetric(s) ? v : v / LB_PER_KG }
    static func wUnit(_ s: AppState) -> String { isMetric(s) ? "kg" : "lb" }
    static func ldDisp(_ s: AppState, _ lb: Double) -> Double { isMetric(s) ? lb / LB_PER_KG : lb }
    static func ldToLb(_ s: AppState, _ v: Double) -> Double { isMetric(s) ? v * LB_PER_KG : v }
    static func ldUnit(_ s: AppState) -> String { isMetric(s) ? "kg" : "lb" }
    static func plateStep(_ s: AppState) -> Double { isMetric(s) ? 2.5 : 5 }

    static func age(_ s: AppState) -> Int {
        if let dob = s.profile.dob {
            let c = Calendar.current.dateComponents([.year], from: Clock.date(dob), to: Date())
            return max(10, c.year ?? 25)
        }
        return s.profile.ageManual ?? 25
    }
    static func bmr(_ s: AppState) -> Double {
        let p = s.profile, sx = p.sex == "male" ? 5.0 : -161.0
        return 10 * p.weightKg + 6.25 * p.heightCm - 5 * Double(age(s)) + sx
    }
    static func formulaMaint(_ s: AppState) -> Double { bmr(s) * (s.profile.activity) }

    // MARK: nutrition
    static func dayEntries(_ s: AppState, _ d: String) -> [FoodEntry] { s.log[d] ?? [] }
    static func dayTotals(_ s: AppState, _ d: String) -> (kcal: Double, p: Double, c: Double, f: Double, micros: [String: Double]) {
        var kcal = 0.0, p = 0.0, c = 0.0, f = 0.0
        var micros = Dictionary(uniqueKeysWithValues: Nutrient.microKeys.map { ($0, 0.0) })
        for e in dayEntries(s, d) {
            kcal += e.kcal; p += e.p; c += e.c; f += e.f
            for k in Nutrient.microKeys { micros[k, default: 0] += e.micros[k] ?? 0 }
        }
        return (kcal, p, c, f, micros)
    }
    static func netCarb(_ t: (kcal: Double, p: Double, c: Double, f: Double, micros: [String: Double])) -> Double {
        max(0, t.c - (t.micros["fiber"] ?? 0))
    }
    static func macroTargets(_ s: AppState) -> (kcal: Double, protein: Double, carbs: Double, fat: Double) {
        let tg = s.targets
        if tg.mode == "fixed", let fx = tg.fixed { return (tg.kcal, fx["p"] ?? 0, fx["c"] ?? 0, fx["f"] ?? 0) }
        let k = tg.kcal, r = tg.ratios
        return (k, (k * (r["p"] ?? 25) / 100 / 4).rounded(),
                   (k * (r["c"] ?? 45) / 100 / 4).rounded(),
                   (k * (r["f"] ?? 30) / 100 / 9).rounded())
    }
    static func loggedDays(_ s: AppState, _ window: Int, upto: String? = nil) -> [(date: String, kcal: Double, p: Double)] {
        var out: [(String, Double, Double)] = []
        for k in s.log.keys.filter({ upto == nil || $0 <= upto! }).sorted(by: >) {
            let t = dayTotals(s, k); if t.kcal > 0 { out.append((k, t.kcal, t.p)) }
            if window > 0 && out.count >= window { break }
        }
        return out.map { (date: $0.0, kcal: $0.1, p: $0.2) }
    }

    // MARK: meals
    /// Entries for a day grouped into meal buckets, in canonical order. Unlabeled entries fall into Snacks.
    static func mealGroups(_ s: AppState, _ d: String) -> [(meal: Meal, entries: [FoodEntry])] {
        let all = dayEntries(s, d)
        return Meal.allCases.compactMap { m in
            let items = all.filter { Meal.from($0.meal) == m }
            return items.isEmpty ? nil : (m, items)
        }
    }
    static func mealTotals(_ entries: [FoodEntry]) -> (kcal: Double, p: Double, c: Double, f: Double) {
        var k = 0.0, p = 0.0, c = 0.0, f = 0.0
        for e in entries { k += e.kcal; p += e.p; c += e.c; f += e.f }
        return (k, p, c, f)
    }

    // MARK: adaptive maintenance
    static func weightSeries(_ s: AppState, upto: String? = nil) -> [(date: String, kg: Double, trend: Double)] {
        let ws = s.weights.filter { upto == nil || $0.date <= upto! }.sorted { $0.date < $1.date }
        let a = 0.25; var e: Double? = nil
        return ws.map { w in e = (e == nil) ? w.kg : a * w.kg + (1 - a) * e!; return (w.date, w.kg, e!) }
    }
    static func bfSeries(_ s: AppState) -> [(date: String, bf: Double)] {
        s.weights.filter { $0.bf != nil }.sorted { $0.date < $1.date }.map { ($0.date, $0.bf ?? 0) }
    }
    static func weeklyRate(_ s: AppState, _ windowDays: Int, upto: String? = nil) -> (rate: Double, span: Int, points: Int)? {
        let ws = weightSeries(s, upto: upto); guard ws.count >= 2 else { return nil }
        let last = ws.last!.date
        let pts = ws.filter { Clock.days($0.date, last) <= windowDays }
        guard pts.count >= 2 else { return nil }
        let span = Clock.days(pts.first!.date, pts.last!.date); guard span >= 5 else { return nil }
        let x0 = Clock.date(pts.first!.date).timeIntervalSince1970
        var n = 0.0, sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0
        for p in pts {
            let x = (Clock.date(p.date).timeIntervalSince1970 - x0) / 86400, y = p.trend
            n += 1; sx += x; sy += y; sxx += x * x; sxy += x * y
        }
        let den = n * sxx - sx * sx; guard den != 0 else { return nil }
        return ((n * sxy - sx * sy) / den * 7, span, pts.count)
    }
    static func intakeAvg(_ s: AppState, _ window: Int, upto: String? = nil) -> Double? {
        var out: [Double] = []
        for k in s.log.keys.filter({ upto == nil || $0 <= upto! }).sorted(by: >) {
            let t = dayTotals(s, k); if t.kcal > 0 { out.append(t.kcal) }
            if out.count >= window { break }
        }
        return out.isEmpty ? nil : out.reduce(0, +) / Double(out.count)
    }
    struct Maint { var ok: Bool; var kcal: Double; var conf: String; var rate: Double? }
    static func maintenance(_ s: AppState, upto: String? = nil) -> Maint {
        guard let ia = intakeAvg(s, 14, upto: upto), let wr = weeklyRate(s, 28, upto: upto) else {
            return Maint(ok: false, kcal: formulaMaint(s).rounded(), conf: "low", rate: nil)
        }
        let k = ia - wr.rate * KCAL_PER_KG / 7
        let n = loggedDays(s, 21).count
        let conf = (n >= 14 && wr.points >= 4) ? "high" : (n >= 8 && wr.points >= 3 ? "med" : "low")
        return Maint(ok: true, kcal: k.rounded(), conf: conf, rate: wr.rate)
    }
    static func goalAdjPerDay(_ s: AppState) -> Double { s.goal.ratePerWeekKg * KCAL_PER_KG / 7 }

    // MARK: adherence
    /// Share of the last `days` days that have a logged meal (0…1).
    static func adherence(_ s: AppState, days: Int = 7) -> Double {
        var hit = 0
        for i in 0..<days {
            let k = Clock.key(Clock.addDays(Date(), -i))
            if dayTotals(s, k).kcal > 0 { hit += 1 }
        }
        return Double(hit) / Double(days)
    }
    /// Per-day "did they log" flags for the last `days` days, oldest first — for the weekly dot strip.
    static func weekDots(_ s: AppState, days: Int = 7) -> [(key: String, logged: Bool, isToday: Bool)] {
        (0..<days).reversed().map { i in
            let d = Clock.addDays(Date(), -i); let k = Clock.key(d)
            return (k, dayTotals(s, k).kcal > 0, Calendar.current.isDateInToday(d))
        }
    }

    // MARK: coach
    struct Coach { var state: String; var verdict: String; var title: String; var msg: String }
    static func coach(_ s: AppState) -> Coach {
        let m = maintenance(s); let wr = weeklyRate(s, 28)
        guard m.ok, let wr else {
            return Coach(state: "wait", verdict: "Gathering data", title: "Keep logging",
                msg: "Log food daily and weigh in a few times this week. Once Caliper has about a week of data it can read your true maintenance and tell you if you're on track.")
        }
        let actual = wr.rate, goalR = s.goal.ratePerWeekKg, diff = actual - goalR
        let tol = max(0.05, abs(goalR) * 0.4 + 0.03)
        let kcalFix = ((goalR - actual) * KCAL_PER_KG / 7).rounded()
        func rD(_ r: Double) -> String { (r > 0 ? "+" : "") + String(format: "%.2f", wDisp(s, r)) + " " + wUnit(s) + "/wk" }
        var proj: Date? = nil
        if let curT = weightSeries(s).last?.trend {
            let goalW = s.goal.goalWeightKg
            if abs(actual) > 0.02 && ((goalW > curT && actual > 0) || (goalW < curT && actual < 0)) {
                proj = Clock.addDays(Date(), Int((goalW - curT) / actual * 7))
            }
        }
        var state = "ok", verdict = "On track", title = "You're on track"
        var msg = "Your trend is moving \(rD(actual)) against a goal of \(rD(goalR)). Keep your target where it is."
        if abs(diff) > tol {
            let fast = goalR >= 0 ? actual > goalR : actual < goalR
            state = "warn"; verdict = fast ? "Faster than goal" : "Slower than goal"
            title = fast ? "Moving faster than planned" : "Not moving fast enough"
            let dir = kcalFix > 0 ? "eat about \(Int(kcalFix)) kcal more a day" : "cut about \(Int(abs(kcalFix))) kcal a day"
            msg = "Your trend is \(rD(actual)) but your goal is \(rD(goalR)). To steer back, \(dir)."
            if (goalR > 0 && actual < 0) || (goalR < 0 && actual > 0) { state = "bad"; verdict = "Going the wrong way" }
        }
        if let proj {
            let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
            msg += " At this rate you'd reach \(String(format: "%.0f", wDisp(s, s.goal.goalWeightKg))) \(wUnit(s)) around \(f.string(from: proj))."
        }
        return Coach(state: state, verdict: verdict, title: title, msg: msg)
    }

    // MARK: training
    static func exName(_ s: AppState, _ exId: String) -> String { s.swaps[exId] ?? Seed.exercise(exId)?.n ?? exId }
    static func repRange(_ exId: String) -> (Int, Int) { Seed.repRange[Seed.exercise(exId)?.kind ?? "isolation"] ?? (10, 15) }
    static func lastSession(_ s: AppState, _ exId: String, before: String? = nil) -> (date: String, sets: [WorkoutSet])? {
        for k in s.workoutLog.keys.filter({ before == nil || $0 < before! }).sorted(by: >) {
            guard gymMatches(s, s.workoutLog[k]) else { continue }
            if let sets = s.workoutLog[k]?.entries[exId], !sets.isEmpty { return (k, sets) }
        }
        return nil
    }
    static func suggestedLoad(_ s: AppState, _ exId: String, _ startLb: Double) -> Double {
        guard let ls = lastSession(s, exId) else { return startLb }
        let top = ls.sets.map { $0.w }.max() ?? startLb
        let topReps = ls.sets.filter { $0.w == top }.map { $0.reps }.max() ?? 0
        return topReps >= repRange(exId).1 ? top + plateStep(s) : top
    }
    /// Estimated 1-rep max (Epley), in lb.
    static func oneRM(_ set: WorkoutSet) -> Double { set.w * (1 + Double(set.reps) / 30.0) }
    /// Best estimated 1RM ever recorded for an exercise, in lb.
    static func bestOneRM(_ s: AppState, _ exId: String) -> (lb: Double, date: String)? {
        var best: (Double, String)? = nil
        for (d, day) in s.workoutLog where gymMatches(s, day) {
            for set in day.entries[exId] ?? [] {
                let e = oneRM(set)
                if best == nil || e > best!.0 { best = (e, d) }
            }
        }
        return best.map { (lb: $0.0, date: $0.1) }
    }
    /// True if any set logged on `day` for `exId` beats the best 1RM from before that day.
    static func isPR(_ s: AppState, _ exId: String, on day: String) -> Bool {
        let todays = (s.workoutLog[day]?.entries[exId] ?? []).map { oneRM($0) }.max() ?? 0
        guard todays > 0 else { return false }
        var prior = 0.0
        for (d, w) in s.workoutLog where d < day && gymMatches(s, w) {
            for set in w.entries[exId] ?? [] { prior = max(prior, oneRM(set)) }
        }
        return todays > prior + 0.01
    }
    static func sessionBurn(_ s: AppState, _ d: String) -> Int {
        guard let w = s.workoutLog[d] else { return 0 }
        let sets = w.entries.values.reduce(0) { $0 + $1.count }
        return Int((Double(sets) * 9).rounded())
    }
    /// The gym currently in use, if multi-gym is set up.
    static func activeGym(_ s: AppState) -> Gym? {
        guard let gyms = s.gyms, !gyms.isEmpty else { return nil }
        return gyms.first { $0.id == s.activeGym } ?? gyms.first
    }
    /// The active program: the active gym's, else the legacy single program, else the built-in split.
    static func program(_ s: AppState) -> [ProgramDay] { activeGym(s)?.program ?? s.program ?? Seed.program }
    static func dayPlan(_ s: AppState, _ date: Date) -> ProgramDay? {
        let dow = Calendar.current.component(.weekday, from: date) - 1
        return program(s).first { $0.dow == dow }
    }
    /// Whether a logged day counts toward the active gym's history (untagged legacy days count for all).
    static func gymMatches(_ s: AppState, _ day: WorkoutDay?) -> Bool {
        guard let active = s.activeGym else { return true }
        guard let g = day?.gym else { return true }
        return g == active
    }
    /// Working-set count per muscle group over the last `days` days — training-volume readout.
    static func weeklyVolume(_ s: AppState, days: Int = 7) -> [(muscle: String, sets: Int)] {
        var counts: [String: Int] = [:]
        let cutoff = Clock.key(Clock.addDays(Date(), -(days - 1)))
        for (d, day) in s.workoutLog where d >= cutoff {
            for (exId, sets) in day.entries {
                let muscle = Seed.exercise(exId)?.muscle ?? "Other"
                counts[muscle, default: 0] += sets.count
            }
        }
        return counts.sorted { $0.value > $1.value }.map { (muscle: $0.key, sets: $0.value) }
    }
    static func sessionVolume(_ s: AppState, _ d: String) -> Double {
        guard let w = s.workoutLog[d] else { return 0 }
        return w.entries.values.flatMap { $0 }.reduce(0) { $0 + $1.w * Double($1.reps) }
    }

    // MARK: recents, frequents & streak
    // Most-recently-logged distinct foods (newest day first), de-duplicated by name.
    static func recentFoods(_ s: AppState, limit: Int = 12) -> [FoodEntry] {
        var seen = Set<String>()
        var out: [FoodEntry] = []
        for k in s.log.keys.sorted(by: >) {
            let entries = s.log[k] ?? []
            for e in entries.reversed() {
                let name = e.name.lowercased()
                if seen.contains(name) { continue }
                seen.insert(name)
                out.append(e)
                if out.count >= limit { return out }
            }
        }
        return out
    }

    // Foods logged on 2+ days, ordered by how often they appear.
    static func frequentFoods(_ s: AppState, limit: Int = 12) -> [FoodEntry] {
        var counts: [String: Int] = [:]
        var sample: [String: FoodEntry] = [:]
        for (_, entries) in s.log {
            for e in entries {
                let name = e.name.lowercased()
                counts[name, default: 0] += 1
                if sample[name] == nil { sample[name] = e }
            }
        }
        let frequent = counts.filter { $0.value >= 2 }.sorted { $0.value > $1.value }
        return frequent.prefix(limit).compactMap { sample[$0.key] }
    }

    // Most recent logged day strictly before the given day key, if any.
    static func previousLoggedDay(_ s: AppState, before day: String) -> String? {
        s.log.keys.filter { $0 < day && !(s.log[$0]?.isEmpty ?? true) }.max()
    }

    // Consecutive days with at least one entry, ending today (an empty today keeps a streak alive).
    static func loggingStreak(_ s: AppState, upto: Date = Date()) -> Int {
        func logged(_ d: Date) -> Bool { !(s.log[Clock.key(d)]?.isEmpty ?? true) }
        var day = upto
        if !logged(day) { day = Clock.addDays(day, -1) }   // today not logged yet — don't zero the streak
        var streak = 0
        while logged(day) { streak += 1; day = Clock.addDays(day, -1) }
        return streak
    }
}
