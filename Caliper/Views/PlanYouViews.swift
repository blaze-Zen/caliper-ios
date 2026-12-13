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
                    VStack(spacing: 0) {
                        Toggle(isOn: Binding(get: { s.autoAdapt }, set: { store.state.autoAdapt = $0; store.save() })) {
                            VStack(alignment: .leading) { Text("Auto-adapt targets").font(.system(size: 15, weight: .semibold))
                                Text("Recalculate from your trend weekly").font(.caption).foregroundStyle(Color.calFaint) }
                        }.tint(.calAccent)
                        Divider().background(Color.calLine).padding(.vertical, 8)
                        Button { showProgram = true } label: {
                            HStack { Text("Training program").font(.system(size: 15, weight: .semibold)); Spacer()
                                Text("5-Day Split").foregroundStyle(Color.calMuted); Image(systemName: "chevron.right").foregroundStyle(Color.calFaint) }
                        }.foregroundStyle(Color.calInk)
                    }.calCard()
                    Text("Caliper reads your true maintenance from how your weight trend moves against what you eat, then targets a surplus or deficit for your goal rate.")
                        .font(.footnote).foregroundStyle(Color.calMuted)
                }.padding(16)
            }
            .background(Color.calBG).navigationTitle("Plan").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showProgram) { ProgramView() }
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
    @AppStorage("AIVisionAPIKey") private var aiKey = ""
    @AppStorage("AIVisionModel") private var aiModel = ""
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
                    SecureField("sk-ant-… vision API key", text: $aiKey)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    TextField("Model (optional, e.g. claude-opus-5-5)", text: $aiModel)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                } header: { Text("Food photo AI") } footer: {
                    Text(aiKey.isEmpty
                         ? "Paste your own Anthropic API key to turn on Photo → macros. Only the photo you pick is sent — nothing else leaves the device."
                         : "Photo → macros is on. Leave the model blank to use the best vision model.")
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
    let dows = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    var body: some View {
        NavigationStack {
            List {
                ForEach(Seed.program.filter { $0.type == "train" }, id: \.dow) { day in
                    Section("\(dows[day.dow]) · \(day.name)") {
                        ForEach(day.ex, id: \.exId) { pe in
                            let rr = Engine.repRange(pe.exId)
                            HStack { Text(Engine.exName(store.state, pe.exId)); Spacer()
                                Text("\(pe.sets)×\(rr.0)–\(rr.1) · \(Int(pe.startLb))lb").font(.caption).foregroundStyle(Color.calFaint) }
                        }
                    }
                }
                Section { Text("6–10 reps compound, 10–15 isolation, 1 RIR. Hit the top of the range, then add weight next session.").font(.caption).foregroundStyle(Color.calMuted) }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("5-Day Split").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
