import SwiftUI

struct PlanView: View {
    @EnvironmentObject var store: Store
    @State private var showProgram = false
    private var s: AppState { store.state }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 13) {
                    targetsCard
                    goalCard
                    gymCard
                    VStack(spacing: 0) {
                        Toggle(isOn: Binding(get: { s.autoAdapt }, set: { store.state.autoAdapt = $0; store.save() })) {
                            VStack(alignment: .leading) { Text("Auto-adapt targets").font(.system(size: 15, weight: .semibold))
                                Text("Recalculate from your trend weekly").font(.caption).foregroundStyle(Color.calFaint) }
                        }.tint(.calAccent)
                    }.calCard()
                    Text("Caliper reads your true maintenance from how your weight trend moves against what you eat, then targets a surplus or deficit for your goal rate.")
                        .font(.footnote).foregroundStyle(Color.calMuted)
                }.padding(16)
            }
            .background(Color.calBG).navigationTitle("Plan").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showProgram) { ProgramView(gymId: s.activeGym) }
    }

    private var gyms: [Gym] { s.gyms ?? [] }
    private var activeGymName: String { Engine.activeGym(s)?.name ?? "Default" }
    private var gymCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Gym")
            Menu {
                ForEach(gyms) { g in
                    Button { store.setActiveGym(g.id) } label: {
                        Label(g.name, systemImage: g.id == s.activeGym ? "checkmark" : "building.2")
                    }
                }
            } label: {
                HStack {
                    Image(systemName: "building.2.fill").foregroundStyle(Color.calAccent)
                    Text(activeGymName).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.calInk)
                    Spacer()
                    Text("switch").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.calAccent)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundStyle(Color.calFaint)
                }
            }
            Divider().background(Color.calLine)
            Button { showProgram = true } label: {
                HStack { Text("Edit \(activeGymName) workout").font(.system(size: 15, weight: .semibold)); Spacer()
                    Text(programLabel).foregroundStyle(Color.calMuted); Image(systemName: "chevron.right").foregroundStyle(Color.calFaint) }
            }.foregroundStyle(Color.calInk)
            Divider().background(Color.calLine)
            NavigationLink { GymsView() } label: {
                HStack { Text("Manage gyms").font(.system(size: 15, weight: .semibold)); Spacer()
                    Text("\(gyms.count)").foregroundStyle(Color.calMuted); Image(systemName: "chevron.right").foregroundStyle(Color.calFaint) }
            }.foregroundStyle(Color.calInk)
        }.calCard()
    }

    private var programLabel: String {
        let n = Engine.program(s).filter { $0.type == "train" }.count
        return "\(n)-day split"
    }
    private var targetsCard: some View {
        let mt = Engine.macroTargets(s)
        return VStack(alignment: .leading, spacing: 12) {
            NavigationLink { TargetsEditor() } label: { SectionHeaderLink(title: "Energy & macros") }
            HStack(spacing: 8) {
                tgt("\(Int(mt.kcal))", "kcal"); tgt("\(Int(mt.protein))", "protein"); tgt("\(Int(mt.carbs))", "net carb"); tgt("\(Int(mt.fat))", "fat")
            }
            Text(targetSrc).font(.caption).foregroundStyle(Color.calMuted)
        }.calCard()
    }
    private func tgt(_ n: String, _ l: String) -> some View {
        VStack(spacing: 2) { Text(n).font(.system(size: 19, weight: .heavy, design: .rounded)); Text(l.uppercased()).font(.system(size: 10, weight: .bold)).foregroundStyle(Color.calFaint) }
            .frame(maxWidth: .infinity).padding(.vertical, 10).background(Color.calBG).clipShape(RoundedRectangle(cornerRadius: 11))
    }
    private var targetSrc: String {
        let m = ["initial": "From your Cronometer setup", "formula": "From your stats", "manual": "Set by you", "auto": "Adapted from your trend"][s.targets.source] ?? ""
        let r = s.targets.mode == "ratio" ? " · \(Int(s.targets.ratios["p"] ?? 0))/\(Int(s.targets.ratios["c"] ?? 0))/\(Int(s.targets.ratios["f"] ?? 0)) P/C/F" : ""
        return m + r
    }
    private var goalCard: some View {
        let g = s.goal, cur = Engine.weightSeries(s).last?.trend ?? s.profile.weightKg
        return VStack(alignment: .leading, spacing: 0) {
            NavigationLink { GoalEditor() } label: { SectionHeaderLink(title: "Weight goal") }.padding(.bottom, 6)
            kv("Current", String(format: "%.1f", Engine.wDisp(s, cur)) + " " + Engine.wUnit(s))
            kv("Goal", String(format: "%.1f", Engine.wDisp(s, g.goalWeightKg)) + " " + Engine.wUnit(s))
            kv("Rate", g.type == "maintain" ? "Maintain" : "\(g.type == "gain" ? "Gain" : "Lose") \(String(format: "%.2f", abs(Engine.wDisp(s, g.ratePerWeekKg)))) \(Engine.wUnit(s))/wk")
        }.calCard()
    }
    private func kv(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(Color.calInk); Spacer(); Text(v).foregroundStyle(Color.calMuted) }
            .font(.system(size: 15)).padding(.vertical, 10).overlay(Divider().background(Color.calLine), alignment: .bottom)
    }
}

struct SectionHeaderLink: View {
    let title: String
    var body: some View {
        HStack { Text(title.uppercased()).font(.system(size: 13, weight: .bold)).tracking(0.8).foregroundStyle(Color.calMuted)
            Spacer(); Text("Edit").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calAccent) }
    }
}

struct YouView: View {
    @EnvironmentObject var store: Store
    @State private var showExport = false
    @State private var exportText = ""
    @State private var showImport = false
    @AppStorage("AIVisionProvider") private var aiProvider = "anthropic"
    @AppStorage("AIVisionAPIKey") private var aiKey = ""
    @AppStorage("AIVisionModel") private var aiModel = ""
    @AppStorage("AIVisionGoogleKey") private var aiGoogleKey = ""
    @AppStorage("AIVisionGoogleModel") private var aiGoogleModel = ""
    @AppStorage("AIVisionOpenRouterKey") private var aiORKey = ""
    @AppStorage("AIVisionOpenRouterModel") private var aiORModel = ""
    @AppStorage("FDCKey") private var fdcKey = ""
    private var s: AppState { store.state }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    NavigationLink { StatsEditor() } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            row("Weight", String(format: "%.1f", Engine.wDisp(s, s.profile.weightKg)) + " " + Engine.wUnit(s))
                            row("Age · Sex", "\(Engine.age(s)) · \(s.profile.sex.capitalized)")
                            row("Body fat", s.profile.bodyFatPct.map { "\(Int($0))%" } ?? "—")
                            row("BMR", "\(Int(Engine.bmr(s))) kcal")
                        }
                    }
                }
                Section("Preferences") {
                    Picker("Units", selection: Binding(get: { s.profile.units }, set: { store.state.profile.units = $0; store.save() })) {
                        Text("Imperial").tag("imperial"); Text("Metric").tag("metric")
                    }
                    NavigationLink("Rest timer") { RestEditor() }
                }
                Section("Health") {
                    Button("Connect Apple Health") { Task { await HealthKitService.shared.requestAuth(); await syncFromHealth() } }
                    Text("Reads your weight and workouts; writes weigh-ins back to Health.").font(.caption).foregroundStyle(Color.calFaint)
                }
                Section {
                    Picker("Provider", selection: $aiProvider) {
                        Text("Claude (Anthropic)").tag("anthropic")
                        Text("Gemini / Gemma (Google)").tag("google")
                        Text("OpenRouter (free models)").tag("openrouter")
                    }
                    if aiProvider == "anthropic" {
                        SecureField("sk-ant-… API key", text: $aiKey)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        TextField("Model (optional, e.g. claude-opus-5-5)", text: $aiModel)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                    } else if aiProvider == "google" {
                        SecureField("Google AI Studio API key", text: $aiGoogleKey)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        TextField("Model (optional, e.g. gemini-3.8-flash)", text: $aiGoogleModel)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                    } else {
                        SecureField("sk-or-… OpenRouter API key", text: $aiORKey)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        TextField("Model (optional, a vision model ending :free)", text: $aiORModel)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                    }
                } header: { Text("Food photo AI") } footer: {
                    Text(photoAIFooter).font(.caption)
                }
                Section {
                    SecureField("USDA FoodData Central key", text: $fdcKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                } header: { Text("Nutrition database") } footer: {
                    Text(fdcKey.isEmpty
                         ? "Optional but recommended. Free key from fdc.nal.usda.gov/api-key-signup. With it, photo items are priced from USDA's verified data (the AI only estimates weights) instead of the model guessing calories."
                         : "Photo items are grounded in USDA FoodData Central. The AI estimates each item's weight; macros and micros come from USDA.")
                        .font(.caption)
                }
                Section("Your data") {
                    Button("Import weight data (CSV)") { showImport = true }
                    Button("Export backup") { exportText = (try? String(data: JSONEncoder().encode(s), encoding: .utf8) ?? "") ?? ""; UIPasteboard.general.string = exportText; showExport = true }
                    Button(role: .destructive) { store.resetAll() } label: { Text("Reset all data") }
                }
                Section {
                    Text("Open Food Facts barcode lookup needs no key. All data except photos you send to the AI stays on-device.")
                        .font(.caption).foregroundStyle(Color.calFaint)
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("You").navigationBarTitleDisplayMode(.inline)
            .alert("Backup copied to clipboard", isPresented: $showExport) { Button("OK") {} }
            .sheet(isPresented: $showImport) { WeightImportView() }
        }
    }
    private var photoAIFooter: String {
        if aiProvider == "google" {
            return aiGoogleKey.isEmpty
                ? "Get a free API key at aistudio.google.com (free tier, rate-limited). Photo → calories, macros & micros. Only the photo you pick is sent."
                : "Photo → calories, macros & micronutrients is on (Google, free tier). Leave the model blank for gemini-3.8-flash."
        }
        if aiProvider == "openrouter" {
            return aiORKey.isEmpty
                ? "Get a free key at openrouter.ai → Keys, then use a vision model whose name ends in :free (e.g. google/gemma-4-31b-it:free). Free models are rate-limited and change often — check openrouter.ai/models if one stops working. Only the photo you pick is sent."
                : "Photo → calories, macros & micronutrients is on (OpenRouter). Leave the model blank for a free Gemma vision model; pick a paid model for more accuracy."
        }
        return aiKey.isEmpty
            ? "Paste your own Anthropic API key to turn on Photo → calories, macros & micros. Most accurate; costs a fraction of a cent per photo. Only the photo you pick is sent."
            : "Photo → calories, macros & micronutrients is on (Claude). Leave the model blank for the best vision model."
    }
    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(Color.calInk); Spacer(); Text(v).foregroundStyle(Color.calMuted) }
    }
    private func syncFromHealth() async {
        if let kg = await HealthKitService.shared.latestWeightKg() {
            store.logWeight(kg: kg, bf: nil)
        }
    }
}

// Minimal editors
struct TargetsEditor: View {
    @EnvironmentObject var store: Store; @Environment(\.dismiss) var dismiss
    @State private var kcal = ""; @State private var p = ""; @State private var c = ""; @State private var f = ""
    private var ratioTotal: Int {
        let pv = Double(p) ?? 0
        let cv = Double(c) ?? 0
        let fv = Double(f) ?? 0
        return Int(pv + cv + fv)
    }
    var body: some View {
        let s = store.state
        Form {
            Section("Energy") { HStack { Text("kcal"); Spacer(); TextField("", text: $kcal).keyboardType(.numberPad).multilineTextAlignment(.trailing) } }
            Section("Macro ratios (%)") {
                HStack { Text("Protein"); Spacer(); TextField("", text: $p).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
                HStack { Text("Carbs"); Spacer(); TextField("", text: $c).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
                HStack { Text("Fat"); Spacer(); TextField("", text: $f).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
                Text("Total \(ratioTotal)% — should be 100%.").font(.caption).foregroundStyle(Color.calMuted)
            }
        }
        .scrollContentBackground(.hidden).background(Color.calBG).navigationTitle("Energy & macros")
        .onAppear { kcal = String(Int(s.targets.kcal)); p = String(Int(s.targets.ratios["p"] ?? 25)); c = String(Int(s.targets.ratios["c"] ?? 45)); f = String(Int(s.targets.ratios["f"] ?? 30)) }
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") {
            store.state.targets.kcal = Double(kcal) ?? s.targets.kcal
            store.state.targets.mode = "ratio"
            store.state.targets.ratios = ["p": Double(p) ?? 25, "c": Double(c) ?? 45, "f": Double(f) ?? 30]
            store.state.targets.source = "manual"; store.save(); dismiss()
        } } }
    }
}

struct GoalEditor: View {
    @EnvironmentObject var store: Store; @Environment(\.dismiss) var dismiss
    @State private var type = "gain"; @State private var goalW = ""; @State private var rate = 0.5
    var body: some View {
        let s = store.state
        Form {
            Picker("Direction", selection: $type) { Text("Lose").tag("lose"); Text("Maintain").tag("maintain"); Text("Gain").tag("gain") }
            if type != "maintain" {
                HStack { Text("Goal weight (\(Engine.wUnit(s)))"); Spacer(); TextField("", text: $goalW).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                Picker("Rate (\(Engine.wUnit(s))/wk)", selection: $rate) { ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { Text(String($0)).tag($0) } }
            }
        }
        .scrollContentBackground(.hidden).background(Color.calBG).navigationTitle("Weight goal")
        .onAppear { type = s.goal.type; goalW = String(format: "%.1f", Engine.wDisp(s, s.goal.goalWeightKg)); rate = abs(Engine.wDisp(s, s.goal.ratePerWeekKg)) }
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") {
            let signed = type == "lose" ? -rate : (type == "gain" ? rate : 0)
            store.state.goal.type = type
            store.state.goal.ratePerWeekKg = Engine.wToKg(s, signed)
            store.state.goal.goalWeightKg = Engine.wToKg(s, Double(goalW) ?? Engine.wDisp(s, s.goal.goalWeightKg))
            store.save(); dismiss()
        } } }
    }
}

struct StatsEditor: View {
    @EnvironmentObject var store: Store; @Environment(\.dismiss) var dismiss
    @State private var sex = "male"; @State private var age = ""; @State private var weight = ""; @State private var bf = ""; @State private var height = ""; @State private var activity = 1.5
    var body: some View {
        let s = store.state
        Form {
            Picker("Sex", selection: $sex) { Text("Male").tag("male"); Text("Female").tag("female") }
            HStack { Text("Age"); Spacer(); TextField("", text: $age).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
            HStack { Text("Weight (\(Engine.wUnit(s)))"); Spacer(); TextField("", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            HStack { Text("Body fat %"); Spacer(); TextField("", text: $bf).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            HStack { Text("Height (cm)"); Spacer(); TextField("", text: $height).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            Picker("Activity", selection: $activity) {
                Text("Mostly sitting").tag(1.2); Text("Lightly active").tag(1.375); Text("Moderately active").tag(1.5); Text("Very active").tag(1.725); Text("Extremely active").tag(1.9)
            }
        }
        .scrollContentBackground(.hidden).background(Color.calBG).navigationTitle("Profile")
        .onAppear { sex = s.profile.sex; age = String(Engine.age(s)); weight = String(format: "%.1f", Engine.wDisp(s, s.profile.weightKg)); bf = s.profile.bodyFatPct.map { String(Int($0)) } ?? ""; height = String(Int(s.profile.heightCm)); activity = s.profile.activity }
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") {
            store.state.profile.sex = sex
            store.state.profile.ageManual = Int(age); store.state.profile.dob = nil
            store.state.profile.weightKg = Engine.wToKg(s, Double(weight) ?? Engine.wDisp(s, s.profile.weightKg))
            store.state.profile.bodyFatPct = Double(bf)
            store.state.profile.heightCm = Double(height) ?? s.profile.heightCm
            store.state.profile.activity = activity
            store.save(); dismiss()
        } } }
    }
}

struct RestEditor: View {
    @EnvironmentObject var store: Store; @Environment(\.dismiss) var dismiss
    @State private var comp = ""; @State private var iso = ""
    var body: some View {
        Form {
            HStack { Text("Compound (sec)"); Spacer(); TextField("", text: $comp).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
            HStack { Text("Isolation (sec)"); Spacer(); TextField("", text: $iso).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
            Text("Your program: 2–3 min compounds, 1–2 min isolation. Timer starts after you log a set and notifies you when rest is up.").font(.caption).foregroundStyle(Color.calMuted)
        }
        .scrollContentBackground(.hidden).background(Color.calBG).navigationTitle("Rest timer")
        .onAppear { comp = String(store.state.settings.restCompound); iso = String(store.state.settings.restIso) }
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") {
            store.state.settings.restCompound = Int(comp) ?? 150; store.state.settings.restIso = Int(iso) ?? 90; store.save(); dismiss()
        } } }
    }
}

struct WeightImportView: View {
    @EnvironmentObject var store: Store; @Environment(\.dismiss) var dismiss
    @State private var text = ""
    @State private var unitKg = true
    @State private var result: String? = nil
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Weight unit in file", selection: $unitKg) { Text("kg").tag(true); Text("lb").tag(false) }
                        .pickerStyle(.segmented)
                } footer: {
                    Text("Paste rows like  2026-12-05,73.7  — a date (or DateTime) column, then weight. A header row is ignored, and existing dates are updated in place.").font(.caption)
                }
                Section("CSV") {
                    Button { if let s = UIPasteboard.general.string { text = s } } label: {
                        Label("Paste from clipboard", systemImage: "doc.on.clipboard")
                    }
                    TextEditor(text: $text).frame(minHeight: 180).font(.system(.footnote, design: .monospaced))
                }
                if let result { Section { Text(result).font(.footnote).foregroundStyle(Color.calMuted) } }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Import weights").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        let r = store.importWeightCSV(text, unitIsKg: unitKg)
                        result = r.parsed == 0 ? "No valid rows found — check the format above."
                                               : "Imported \(r.parsed) weigh-ins (\(r.added) new). Your trend and maintenance will update."
                    }
                    .bold().disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct ProgramView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: Store
    var gymId: String? = nil
    @State private var days: [ProgramDay] = []
    @State private var addingTo: IntId? = nil
    @State private var confirmReset = false
    private let dows = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    private var gymName: String? { (store.state.gyms ?? []).first { $0.id == gymId }?.name }
    private func loadDays() -> [ProgramDay] {
        if let gymId, let g = (store.state.gyms ?? []).first(where: { $0.id == gymId }) {
            return g.program.sorted { $0.dow < $1.dow }
        }
        return Engine.program(store.state).sorted { $0.dow < $1.dow }
    }
    private func commit() {
        if let gymId { store.saveGymProgram(gymId, days) } else { store.saveProgram(days) }
        Haptic.success(); dismiss()
    }
    private func doReset() {
        if let gymId { store.saveGymProgram(gymId, Seed.program) } else { store.resetProgram() }
        dismiss()
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(days.indices, id: \.self) { di in dayEditor(di) }
                Section {
                    Button(role: .destructive) { confirmReset = true } label: { Label("Reset to default split", systemImage: "arrow.counterclockwise") }
                } footer: {
                    Text("Train days drive your Train tab and the widget. 6–10 reps compound, 10–15 isolation, ~1 RIR. Changes save when you tap Save.").font(.caption)
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle(gymName ?? "Training program").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { commit() }.bold() }
            }
            .onAppear { if days.isEmpty { days = loadDays() } }
            .sheet(item: $addingTo) { item in
                ExercisePickerView { exId in
                    days[item.value].ex.append(ProgramExercise(exId: exId, sets: 2, startLb: 100))
                }
            }
            .alert("Reset program?", isPresented: $confirmReset) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) { doReset() }
            } message: { Text("This restores the built-in 5-day split. Your logged workouts are not affected.") }
        }
    }

    // Explicit bindings into the @State array (index-subscripting a projected binding isn't supported).
    private func nameBinding(_ di: Int) -> Binding<String> {
        Binding(get: { days[di].name }, set: { days[di].name = $0 })
    }
    private func typeBinding(_ di: Int) -> Binding<String> {
        Binding(get: { days[di].type }, set: { days[di].type = $0 })
    }
    private func setsBinding(_ di: Int, _ ei: Int) -> Binding<Int> {
        Binding(get: { days[di].ex[ei].sets }, set: { days[di].ex[ei].sets = $0 })
    }
    private func weightBinding(_ di: Int, _ ei: Int) -> Binding<Double> {
        Binding(get: { days[di].ex[ei].startLb }, set: { days[di].ex[ei].startLb = $0 })
    }

    @ViewBuilder private func dayEditor(_ di: Int) -> some View {
        let day = days[di]
        Section {
            HStack {
                TextField("Day name", text: nameBinding(di)).font(.system(size: 15, weight: .semibold))
                Picker("", selection: typeBinding(di)) { Text("Train").tag("train"); Text("Rest").tag("rest") }
                    .pickerStyle(.segmented).frame(width: 150)
            }
            if day.type == "train" {
                ForEach(day.ex.indices, id: \.self) { ei in exerciseRow(di, ei) }
                    .onDelete { idx in days[di].ex.remove(atOffsets: idx) }
                Button { addingTo = IntId(di) } label: { Label("Add exercise", systemImage: "plus.circle.fill") }
                    .foregroundStyle(Color.calAccent)
                if day.ex.isEmpty { Text("No exercises yet — add a few.").font(.caption).foregroundStyle(Color.calFaint) }
            }
        } header: { Text(dows[day.dow]) }
    }

    @ViewBuilder private func exerciseRow(_ di: Int, _ ei: Int) -> some View {
        let pe = days[di].ex[ei]
        VStack(alignment: .leading, spacing: 6) {
            Text(Engine.exName(store.state, pe.exId)).font(.system(size: 15, weight: .semibold))
            HStack(spacing: 14) {
                Stepper("\(pe.sets) sets", value: setsBinding(di, ei), in: 1...6).font(.system(size: 13))
                HStack(spacing: 4) {
                    Text("Start").font(.system(size: 13)).foregroundStyle(Color.calFaint)
                    TextField("0", value: weightBinding(di, ei), format: .number).keyboardType(.decimalPad)
                        .frame(width: 54).multilineTextAlignment(.trailing)
                    Text("lb").font(.system(size: 13)).foregroundStyle(Color.calFaint)
                }
            }
        }.padding(.vertical, 2)
    }
}

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    let onPick: (String) -> Void
    @State private var query = ""
    private var groups: [(muscle: String, items: [ExerciseDef])] {
        let filtered = query.isEmpty ? Seed.exercises
            : Seed.exercises.filter { $0.n.lowercased().contains(query.lowercased()) || $0.muscle.lowercased().contains(query.lowercased()) }
        let byMuscle = Dictionary(grouping: filtered) { $0.muscle }
        return byMuscle.keys.sorted().map { (muscle: $0, items: byMuscle[$0] ?? []) }
    }
    var body: some View {
        NavigationStack {
            List {
                Section { TextField("Search exercises…", text: $query) }
                ForEach(groups, id: \.muscle) { g in
                    Section(g.muscle) {
                        ForEach(g.items) { ex in
                            Button { onPick(ex.id); Haptic.tap(); dismiss() } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(ex.n).foregroundStyle(Color.calInk)
                                        Text("\(ex.equipment) · \(ex.kind == "compound" ? "Compound" : "Isolation")").font(.caption).foregroundStyle(Color.calFaint)
                                    }
                                    Spacer(); Image(systemName: "plus.circle.fill").foregroundStyle(Color.calAccent)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Add exercise").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct GymsView: View {
    @EnvironmentObject var store: Store
    @State private var newName = ""
    @State private var editingGym: IdentifiedString? = nil

    private var gyms: [Gym] { store.state.gyms ?? [] }
    private func trainDays(_ g: Gym) -> Int { g.program.filter { $0.type == "train" }.count }
    private func nameBinding(_ id: String) -> Binding<String> {
        Binding(get: { (store.state.gyms ?? []).first { $0.id == id }?.name ?? "" },
                set: { store.renameGym(id, $0) })
    }

    var body: some View {
        List {
            Section("Your gyms") {
                ForEach(gyms) { g in
                    HStack(spacing: 12) {
                        Button { store.setActiveGym(g.id) } label: {
                            Image(systemName: g.id == store.state.activeGym ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(Color.calAccent)
                        }.buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 2) {
                            TextField("Gym name", text: nameBinding(g.id)).font(.system(size: 15, weight: .semibold))
                            Text("\(trainDays(g))-day split").font(.caption).foregroundStyle(Color.calFaint)
                        }
                        Spacer()
                        Button("Plan →") { editingGym = IdentifiedString(g.id) }
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calAccent)
                    }
                }
                .onDelete { idx in idx.map { gyms[$0].id }.forEach { store.deleteGym($0) } }
            }
            Section("Add a gym") {
                HStack {
                    TextField("e.g. Crunch, Home, Hotel", text: $newName)
                    Button("Add") { store.addGym(name: newName); newName = "" }
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            Section { Text("Switching gyms changes your active workout and keeps weights/progression separate per gym — so a machine that loads differently at each place tracks on its own. A new gym starts from your current plan; edit its exercises to match the equipment.").font(.caption).foregroundStyle(Color.calMuted) }
        }
        .scrollContentBackground(.hidden).background(Color.calBG)
        .navigationTitle("Gyms").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingGym) { item in ProgramView(gymId: item.value) }
    }
}

struct IntId: Identifiable { let value: Int; var id: Int { value }; init(_ v: Int) { value = v } }

// MARK: - First-run onboarding
struct OnboardingView: View {
    @EnvironmentObject var store: Store
    let onDone: () -> Void

    @State private var step = 0
    @State private var units = "imperial"
    @State private var sex = "male"
    @State private var age = ""
    @State private var ft = ""
    @State private var inch = ""
    @State private var cm = ""
    @State private var weight = ""
    @State private var bf = ""
    @State private var activity = 1.5
    @State private var goalType = "gain"
    @State private var goalW = ""
    @State private var rate = 0.5
    @State private var macro = 0   // 0 balanced, 1 high-protein, 2 lower-carb

    private var isMetric: Bool { units == "metric" }
    private var wUnit: String { isMetric ? "kg" : "lb" }

    var body: some View {
        VStack(spacing: 0) {
            progressBar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch step {
                    case 0: welcome
                    case 1: aboutYou
                    case 2: goalStep
                    default: macroStep
                    }
                }.padding(20)
            }
            footer
        }
        .background(Color.calBG).foregroundStyle(Color.calInk)
    }

    private var progressBar: some View {
        HStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { i in
                Capsule().fill(i <= step ? Color.calAccent : Color.calSurface2).frame(height: 4)
            }
        }.padding(.horizontal, 20).padding(.top, 18)
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            ZStack {
                Circle().stroke(LinearGradient.calFlame, lineWidth: 5).frame(width: 64, height: 64)
                Image(systemName: "flame.fill").font(.system(size: 26)).foregroundStyle(Color.calAccent)
            }.padding(.top, 20)
            Text("Welcome to Caliper").font(.system(size: 30, weight: .heavy, design: .rounded))
            Text("Your coach for nutrition and training in one place. Caliper learns your true metabolism from your weight trend and intake, then adapts your targets every week — no guesswork.")
                .font(.system(size: 16)).foregroundStyle(Color.calMuted)
            VStack(alignment: .leading, spacing: 12) {
                feature("fork.knife", "Log food by meal, barcode, or AI photo")
                feature("dumbbell.fill", "Train your program with progressive overload")
                feature("chart.line.uptrend.xyaxis", "Adaptive targets that adjust to your results")
            }.padding(.top, 6)
            Picker("Units", selection: $units) { Text("Imperial (lb)").tag("imperial"); Text("Metric (kg)").tag("metric") }
                .pickerStyle(.segmented).padding(.top, 8)
        }
    }
    private func feature(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundStyle(Color.calAccent).frame(width: 26)
            Text(text).font(.system(size: 15, weight: .semibold))
        }
    }

    private var aboutYou: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("About you", "This sets your starting calorie estimate.")
            labeled("Sex") {
                Picker("", selection: $sex) { Text("Male").tag("male"); Text("Female").tag("female") }.pickerStyle(.segmented)
            }
            inputRow("Age", $age, "years")
            if isMetric {
                inputRow("Height", $cm, "cm")
            } else {
                labeled("Height") {
                    HStack(spacing: 8) {
                        field($ft); Text("ft").foregroundStyle(Color.calFaint)
                        field($inch); Text("in").foregroundStyle(Color.calFaint)
                    }
                }
            }
            inputRow("Weight", $weight, wUnit)
            inputRow("Body fat % (optional)", $bf, "%")
            labeled("Daily activity") {
                Picker("", selection: $activity) {
                    Text("Sedentary").tag(1.2); Text("Light").tag(1.375); Text("Moderate").tag(1.5)
                    Text("Very active").tag(1.725); Text("Athlete").tag(1.9)
                }.pickerStyle(.menu).tint(.calAccent)
            }
        }
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("Your goal", "Caliper targets a surplus or deficit to hit this rate.")
            labeled("Direction") {
                Picker("", selection: $goalType) { Text("Lose").tag("lose"); Text("Maintain").tag("maintain"); Text("Gain").tag("gain") }.pickerStyle(.segmented)
            }
            if goalType != "maintain" {
                inputRow("Goal weight", $goalW, wUnit)
                labeled("Rate (\(wUnit)/week)") {
                    Picker("", selection: $rate) { ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { Text(String($0)).tag($0) } }.pickerStyle(.segmented)
                }
                Text(goalType == "gain"
                     ? "A slower gain (0.25–0.5) keeps more of the added weight as muscle."
                     : "0.5–1% of bodyweight a week preserves muscle while losing fat.")
                    .font(.footnote).foregroundStyle(Color.calMuted)
            } else {
                Text("You'll aim to hold your current weight. Caliper will keep your intake at maintenance.")
                    .font(.footnote).foregroundStyle(Color.calMuted)
            }
        }
    }

    private var macroStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("Macro split", "How to divide your calories. You can change this anytime.")
            ForEach(0..<3, id: \.self) { i in
                Button { Haptic.tap(); macro = i } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(macroName(i)).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.calInk)
                            Text(macroDesc(i)).font(.system(size: 13)).foregroundStyle(Color.calMuted)
                        }
                        Spacer()
                        Image(systemName: macro == i ? "largecircle.fill.circle" : "circle").foregroundStyle(Color.calAccent).font(.system(size: 20))
                    }.calCard()
                }
            }
            Text("Caliper starts with a formula estimate, then dials in your real numbers as you log.")
                .font(.footnote).foregroundStyle(Color.calMuted).padding(.top, 4)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if step > 0 {
                SecondaryButton(title: "Back") { withAnimation { step -= 1 } }
            }
            PrimaryButton(title: step == 3 ? "Start" : "Continue") {
                if step == 3 { finish() } else { withAnimation { step += 1 } }
            }
        }.padding(16).background(Color.calBG)
    }

    // MARK: helpers
    private func stepTitle(_ t: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t).font(.system(size: 26, weight: .heavy, design: .rounded))
            Text(sub).font(.system(size: 14)).foregroundStyle(Color.calMuted)
        }
    }
    private func labeled<V: View>(_ label: String, @ViewBuilder _ content: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label.uppercased()).font(.system(size: 12, weight: .bold)).tracking(0.5).foregroundStyle(Color.calMuted)
            content()
        }
    }
    private func inputRow(_ label: String, _ b: Binding<String>, _ unit: String) -> some View {
        labeled(label) {
            HStack { field(b); Text(unit).foregroundStyle(Color.calFaint) }
        }
    }
    private func field(_ b: Binding<String>) -> some View {
        TextField("0", text: b).keyboardType(.decimalPad)
            .padding(12).background(Color.calSurface).overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.calLine)).clipShape(RoundedRectangle(cornerRadius: 11))
    }
    private func macroName(_ i: Int) -> String { ["Balanced", "High protein", "Lower carb"][i] }
    private func macroDesc(_ i: Int) -> String { ["30% protein · 40% carb · 30% fat", "35% protein · 40% carb · 25% fat", "35% protein · 25% carb · 40% fat"][i] }
    private func macroRatios(_ i: Int) -> (Double, Double, Double) { [(30, 40, 30), (35, 40, 25), (35, 25, 40)][i] }

    private func finish() {
        let lbPerKg = Engine.LB_PER_KG
        let w = Double(weight) ?? (isMetric ? 75 : 165)
        let weightKg = isMetric ? w : w / lbPerKg
        let heightCm: Double = isMetric ? (Double(cm) ?? 175)
            : ((Double(ft) ?? 5) * 12 + (Double(inch) ?? 9)) * Engine.CM_PER_IN
        let gW = Double(goalW) ?? w
        let goalKg = isMetric ? gW : gW / lbPerKg
        let signedRate = goalType == "lose" ? -rate : (goalType == "gain" ? rate : 0)
        let rateKg = isMetric ? signedRate : signedRate / lbPerKg
        let (pr, cr, fr) = macroRatios(macro)
        store.state.profile.units = units
        store.applyOnboarding(sex: sex, age: Int(age) ?? 25, heightCm: heightCm, weightKg: weightKg,
                              bodyFat: Double(bf), activity: activity,
                              goalType: goalType, goalWeightKg: goalKg, ratePerWeekKg: rateKg,
                              protein: pr, carb: cr, fat: fr)
        Haptic.success()
        onDone()
    }
}
