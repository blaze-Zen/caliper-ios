import SwiftUI
import PhotosUI

struct AddFoodView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    var editing: FoodEntry? = nil
    var initialMeal: Meal? = nil

    @State private var query = ""
    @State private var name = ""
    @State private var kcal = ""
    @State private var p = ""
    @State private var c = ""
    @State private var f = ""
    @State private var fiber = ""
    @State private var amount = "1"
    @State private var baseVals: [String: Double]? = nil
    @State private var aiMicros: [String: Double]? = nil   // full micro estimate from the photo AI
    @State private var unit = "ea"
    @State private var meal: Meal = .snack
    @State private var photoData: Data? = nil
    @State private var photoItem: PhotosPickerItem? = nil
    @State private var showScanner = false
    @State private var aiBusy = false
    @State private var aiError: String? = nil
    @State private var aiNote: String? = nil
    @State private var aiItems: [ResolvedItem] = []   // photo items, editable by weight
    @State private var aiHidden: [String] = []
    @State private var liveResults: [FoodDef] = []    // USDA + Open Food Facts text search
    @State private var liveSearching = false

    private var s: AppState { store.state }
    private var isEdit: Bool { editing != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal") {
                    Picker("Meal", selection: $meal) {
                        ForEach(Meal.allCases) { Text($0.label).tag($0) }
                    }.pickerStyle(.segmented)
                }

                if !isEdit { captureSection; searchSection }

                if let photoData, let ui = UIImage(data: photoData) {
                    Section {
                        Image(uiImage: ui).resizable().scaledToFit().frame(maxHeight: 160).clipShape(RoundedRectangle(cornerRadius: 10))
                        if let aiNote { Label(aiNote, systemImage: "sparkles").font(.caption).foregroundStyle(Color.calMuted) }
                    }
                }

                if !aiItems.isEmpty { detectedItemsSection }

                Section("Entry") {
                    TextField("Name", text: $name)
                    HStack { Text("Calories"); Spacer(); num($kcal) }
                    HStack { Text(unit == "ea" ? "Servings" : "Grams"); Spacer(); num($amount).onChange(of: amount) { applyAmount() } }
                }
                Section("Macros") {
                    HStack { Text("Protein"); Spacer(); num($p); Text("g").foregroundStyle(Color.calFaint) }
                    HStack { Text("Carbs"); Spacer(); num($c); Text("g").foregroundStyle(Color.calFaint) }
                    HStack { Text("Fat"); Spacer(); num($f); Text("g").foregroundStyle(Color.calFaint) }
                    HStack { Text("Fiber"); Spacer(); num($fiber); Text("g").foregroundStyle(Color.calFaint) }
                }
                if isEdit {
                    Section { Button(role: .destructive) { store.deleteFood(editing!.id, on: date); dismiss() } label: { Text("Delete entry") } }
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle(isEdit ? "Edit entry" : "Add food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(isEdit ? "Save" : "Add") { submit() }.bold() }
            }
            .onAppear(perform: onAppearSetup)
            .onChange(of: photoItem) { Task { await handlePhoto() } }
            .fullScreenCover(isPresented: $showScanner) {
                BarcodeScannerScreen { code in showScanner = false; Task { await lookupBarcode(code) } } onCancel: { showScanner = false }
            }
        }
    }

    private var captureSection: some View {
        Section("Capture") {
            PhotosPicker(selection: $photoItem, matching: .images) {
                Label(aiBusy ? "Analyzing photo…" : "Photo → macros (AI)", systemImage: "camera.fill")
                    .font(.system(size: 15, weight: .semibold))
            }.disabled(aiBusy)
            Button { showScanner = true } label: { Label("Scan barcode", systemImage: "barcode.viewfinder") }
            if let aiError { Text(aiError).font(.caption).foregroundStyle(Color.calOver) }
        }
    }

    @ViewBuilder private var searchSection: some View {
        Section("Food database") {
            TextField("Search any food…", text: $query)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .task(id: query) { await runLiveSearch() }
            ForEach(matches, id: \.id) { fd in
                Button { fill(fd) } label: { foodResultRow(fd, badge: nil) }
            }
            if liveSearching {
                HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Searching databases…").font(.caption).foregroundStyle(Color.calFaint) }
            }
            ForEach(liveResults, id: \.id) { fd in
                Button { pickLive(fd) } label: { foodResultRow(fd, badge: fd.cat == "USDA" ? "USDA" : "Branded") }
            }
            if !query.isEmpty && !liveSearching && matches.isEmpty && liveResults.isEmpty {
                Text(FDC.hasKey ? "No matches. Try a simpler term, or scan the barcode."
                                : "Add a free USDA key in You → Nutrition database to search millions more foods by name.")
                    .font(.caption).foregroundStyle(Color.calFaint)
            }
        }
        if query.isEmpty && !recents.isEmpty {
            Section("Recent — tap to log again") { ForEach(recents) { quickRow($0) } }
        }
        if query.isEmpty && !frequents.isEmpty {
            Section("Frequent") { ForEach(frequents) { quickRow($0) } }
        }
    }

    private func num(_ b: Binding<String>) -> some View {
        TextField("0", text: b).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90)
    }

    private func foodResultRow(_ fd: FoodDef, badge: String?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(fd.n).foregroundStyle(Color.calInk).lineLimit(1)
                Text(servingDesc(fd)).font(.caption).foregroundStyle(Color.calFaint)
            }
            Spacer()
            if let badge {
                Text(badge).font(.system(size: 9, weight: .heavy)).foregroundStyle(Color.calAccent)
                    .padding(.horizontal, 5).padding(.vertical, 1.5)
                    .background(Color.calAccent.opacity(0.16)).clipShape(Capsule())
            }
            Image(systemName: "plus.circle.fill").foregroundStyle(Color.calAccent)
        }
    }

    // Debounced live search across USDA (generic) + Open Food Facts (branded). Cancels on new keystroke via .task(id:).
    private func runLiveSearch() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { liveResults = []; liveSearching = false; return }
        try? await Task.sleep(nanoseconds: 350_000_000)
        if Task.isCancelled { return }
        liveSearching = true; defer { liveSearching = false }
        var out: [FoodDef] = FDC.hasKey ? await FDC.search(q) : []
        if Task.isCancelled { return }
        if out.count < 10 {
            let off = await OpenFoodFacts.search(q)
            if Task.isCancelled { return }
            var seen = Set(out.map { $0.n.lowercased() })
            for fd in off where !seen.contains(fd.n.lowercased()) { out.append(fd); seen.insert(fd.n.lowercased()) }
        }
        if Task.isCancelled { return }
        let localIds = Set((s.customFoods + Seed.foods).map { $0.id })   // don't duplicate local matches
        out.removeAll { localIds.contains($0.id) }
        liveResults = Array(out.prefix(30))
    }

    // Pick a live result: cache it for offline reuse/recents, then fill the form.
    private func pickLive(_ fd: FoodDef) {
        if !s.customFoods.contains(where: { $0.id == fd.id }) {
            store.state.customFoods.insert(fd, at: 0); store.save()
        }
        fill(fd)
    }

    // MARK: detected items (editable weights → macros recompute from USDA / AI basis)
    @ViewBuilder private var detectedItemsSection: some View {
        Section {
            ForEach(aiItems.indices, id: \.self) { i in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(aiItems[i].name).foregroundStyle(Color.calInk).lineLimit(1)
                        Text(aiItems[i].source == "USDA" ? "USDA FoodData Central" : "model estimate")
                            .font(.caption2).foregroundStyle(aiItems[i].source == "USDA" ? Color.calGood : Color.calFaint)
                    }
                    Spacer()
                    TextField("0", text: gramsBinding(i)).keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing).frame(width: 56)
                    Text("g").foregroundStyle(Color.calFaint)
                }
            }
            if !aiHidden.isEmpty {
                Label("Assumed: " + aiHidden.joined(separator: ", "), systemImage: "drop.fill")
                    .font(.caption).foregroundStyle(Color.calMuted)
            }
        } header: { Text("Detected items — edit weights") }
        footer: { Text(aiItems.contains { $0.source == "USDA" }
                       ? "Weights are the AI's estimate; macros and micros come from USDA. Tap a weight to correct it."
                       : "Add a USDA FoodData Central key in You → Nutrition database to price these from verified data.")
                    .font(.caption) }
    }
    private func gramsBinding(_ i: Int) -> Binding<String> {
        Binding(get: { aiItems.indices.contains(i) ? String(Int(aiItems[i].grams)) : "" },
                set: { if aiItems.indices.contains(i) { aiItems[i].grams = Double($0) ?? 0; applyItemTotals() } })
    }
    private func applyItemTotals() {
        var t: [String: Double] = [:]
        for it in aiItems {
            let scale = it.grams / 100
            for (k, v) in it.per100 { t[k, default: 0] += v * scale }
        }
        kcal = String(Int((t["kcal"] ?? 0).rounded()))
        p = fmt(t["p"] ?? 0); c = fmt(t["c"] ?? 0); f = fmt(t["f"] ?? 0); fiber = fmt(t["fiber"] ?? 0)
        var m: [String: Double] = [:]
        for k in Nutrient.microKeys { m[k] = t[k] ?? 0 }
        aiMicros = m
    }
    private func resolveItems(_ items: [FoodPhotoAI.Item]) async -> [ResolvedItem] {
        var out: [ResolvedItem] = []
        for it in items {
            let g = max(it.grams, 1)
            if FDC.hasKey, let per100 = await FDC.lookup(it.food) {
                out.append(ResolvedItem(name: it.food, grams: g, per100: per100, source: "USDA"))
            } else {
                let s = 100.0 / g   // derive a per-100g basis from the model's own per-item macros
                out.append(ResolvedItem(name: it.food, grams: g,
                    per100: ["kcal": it.kcal * s, "p": it.p * s, "c": it.c * s, "f": it.f * s], source: "AI"))
            }
        }
        return out
    }

    private var recents: [FoodEntry] { Engine.recentFoods(s, limit: 8) }
    private var frequents: [FoodEntry] {
        let recentNames = Set(recents.map { $0.name.lowercased() })
        return Engine.frequentFoods(s, limit: 10).filter { !recentNames.contains($0.name.lowercased()) }.prefix(6).map { $0 }
    }
    private func quickRow(_ e: FoodEntry) -> some View {
        Button { store.quickAdd(e, on: date, meal: meal); Haptic.success(); dismiss() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(e.name).foregroundStyle(Color.calInk).lineLimit(1)
                    Text("\(Int(e.kcal)) kcal · \(Int(e.p))P \(Int(e.c))C \(Int(e.f))F")
                        .font(.caption).foregroundStyle(Color.calFaint)
                }
                Spacer()
                Image(systemName: "arrow.counterclockwise.circle.fill").foregroundStyle(Color.calAccent)
            }
        }
    }

    private var matches: [FoodDef] {
        let all = s.customFoods + Seed.foods
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        return (q.isEmpty ? all : all.filter { $0.n.lowercased().contains(q) }).prefix(25).map { $0 }
    }
    private func servingDesc(_ fd: FoodDef) -> String {
        let scale = fd.unit == "ea" ? 1 : (fd.grams == 0 ? 1 : fd.grams / 100)
        return "\(Int((fd.vals["kcal"] ?? 0) * scale)) kcal · per \(fd.unit == "ea" ? "item" : "\(Int(fd.grams))g")"
    }

    private func fill(_ fd: FoodDef) {
        baseVals = fd.vals; aiMicros = nil; aiItems = []; aiHidden = []; unit = fd.unit; name = fd.n
        amount = unit == "ea" ? "1" : String(Int(fd.grams == 0 ? 100 : fd.grams))
        applyAmount()
    }
    private func applyAmount() {
        guard let b = baseVals, let q = Double(amount) else { return }
        let scale = unit == "ea" ? q : q / 100
        kcal = String(Int((b["kcal"] ?? 0) * scale)); p = fmt((b["p"] ?? 0) * scale); c = fmt((b["c"] ?? 0) * scale)
        f = fmt((b["f"] ?? 0) * scale); fiber = fmt((b["fiber"] ?? 0) * scale)
    }
    private func fmt(_ d: Double) -> String { String(format: "%.1f", d) }

    private func onAppearSetup() {
        if let e = editing {
            name = e.name; kcal = String(Int(e.kcal)); p = fmt(e.p); c = fmt(e.c); f = fmt(e.f)
            fiber = fmt(e.micros["fiber"] ?? 0); photoData = e.photoData
            meal = Meal.from(e.meal)
        } else {
            meal = initialMeal ?? Meal.now()
        }
    }

    private func submit() {
        var micros: [String: Double] = [:]
        if let b = baseVals, let q = Double(amount) {
            let scale = unit == "ea" ? q : q / 100
            for k in Nutrient.microKeys { micros[k] = (b[k] ?? 0) * scale }
        } else if let aiMicros { micros = aiMicros }      // photo AI's full micro estimate
        else if let e = editing { micros = e.micros }
        micros["fiber"] = Double(fiber) ?? 0
        let entry = FoodEntry(id: editing?.id ?? UUID(),
            name: name.isEmpty ? "Food" : name,
            kcal: Double(kcal) ?? 0, p: Double(p) ?? 0, c: Double(c) ?? 0, f: Double(f) ?? 0,
            micros: micros, qtyLabel: baseVals != nil ? (unit == "ea" ? "\(amount)×" : "\(amount)g") : "",
            photoData: photoData, meal: meal.rawValue,
            aiEstimated: (baseVals == nil && aiMicros != nil) ? true : editing?.aiEstimated)
        if isEdit { store.updateFood(entry, on: date) } else { store.addFood(entry, on: date) }
        Haptic.success()
        dismiss()
    }

    // MARK: barcode
    private func lookupBarcode(_ code: String) async {
        if let fid = s.barcodes[code], let fd = (s.customFoods + Seed.foods).first(where: { $0.id == fid }) {
            fill(fd); return
        }
        if let fd = await OpenFoodFacts.lookup(code) {
            store.state.customFoods.insert(fd, at: 0)
            store.state.barcodes[code] = fd.id; store.save()
            fill(fd)
        } else { aiError = "Barcode \(code) not found in Open Food Facts. Enter it manually; it'll be saved for next time." }
    }

    // MARK: AI photo
    private func handlePhoto() async {
        guard let item = photoItem, let data = try? await item.loadTransferable(type: Data.self),
              let ui = UIImage(data: data) else { return }
        photoData = ui.jpegData(compressionQuality: 0.7).flatMap { shrink($0) }
        aiError = nil; aiNote = nil; aiBusy = true
        defer { aiBusy = false }
        do {
            let r = try await FoodPhotoAI.estimate(image: ui)
            name = r.name; baseVals = nil; aiHidden = r.hidden
            let items = await resolveItems(r.items)
            if items.isEmpty {
                aiItems = []
                kcal = String(Int(r.kcal)); p = fmt(r.p); c = fmt(r.c); f = fmt(r.f); fiber = fmt(r.fiber)
                aiMicros = r.micros
            } else {
                aiItems = items
                applyItemTotals()   // sets kcal/macros/fiber/micros from the resolved items
            }
            let grounded = items.contains { $0.source == "USDA" }
            if grounded {
                aiNote = "Weights estimated by AI; macros priced from USDA. Edit any weight below."
            } else {
                let conf = r.confidence.isEmpty ? "" : "\(r.confidence.capitalized) confidence. "
                aiNote = conf + (r.note.isEmpty ? "Review and adjust if needed." : r.note)
            }
        } catch FoodPhotoAI.AIError.noKey {
            aiError = "Add your vision API key in You → Food photo AI to enable photo recognition. Photo attached — enter macros manually."
        } catch { aiError = "Couldn't analyze the photo. Enter macros manually. (\(error.localizedDescription))" }
    }
    private func shrink(_ data: Data) -> Data? {
        guard let img = UIImage(data: data) else { return data }
        let maxDim: CGFloat = 420, scale = min(1, maxDim / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let r = UIGraphicsImageRenderer(size: size)
        return r.jpegData(withCompressionQuality: 0.7) { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

// Fast calorie/macro entry without searching — for when you just know the numbers.
struct QuickAddView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    var initialMeal: Meal? = nil

    @State private var name = ""
    @State private var kcal = ""
    @State private var p = ""
    @State private var c = ""
    @State private var f = ""
    @State private var meal: Meal = .snack

    var body: some View {
        NavigationStack {
            Form {
                Section("Meal") {
                    Picker("Meal", selection: $meal) { ForEach(Meal.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
                }
                Section("Quick add") {
                    TextField("Label (optional)", text: $name)
                    HStack { Text("Calories"); Spacer(); field($kcal); Text("kcal").foregroundStyle(Color.calFaint) }
                    HStack { Text("Protein"); Spacer(); field($p); Text("g").foregroundStyle(Color.calFaint) }
                    HStack { Text("Carbs"); Spacer(); field($c); Text("g").foregroundStyle(Color.calFaint) }
                    HStack { Text("Fat"); Spacer(); field($f); Text("g").foregroundStyle(Color.calFaint) }
                }
                Section { Text("Logs a one-off entry with just these numbers. Great for restaurant meals or a label you already have.").font(.caption).foregroundStyle(Color.calMuted) }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Quick add").navigationBarTitleDisplayMode(.inline)
            .onAppear { meal = initialMeal ?? Meal.now() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let entry = FoodEntry(name: name.isEmpty ? "Quick add" : name,
                            kcal: Double(kcal) ?? 0, p: Double(p) ?? 0, c: Double(c) ?? 0, f: Double(f) ?? 0,
                            micros: ["fiber": 0], meal: meal.rawValue)
                        store.addFood(entry, on: date); Haptic.success(); dismiss()
                    }.bold().disabled((Double(kcal) ?? 0) <= 0)
                }
            }
        }
    }
    private func field(_ b: Binding<String>) -> some View {
        TextField("0", text: b).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
    }
}

struct RecommendView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    struct Rec: Identifiable {
        let food: FoodDef, kcal: Int, prot: Int
        var id: String { food.id }
        var subtitle: String {
            let serving = food.unit == "ea" ? "1 serving" : "\(Int(food.grams))g"
            return "\(serving) · \(kcal) kcal · \(prot)P"
        }
    }

    private func scale(_ fd: FoodDef) -> Double {
        if fd.unit == "ea" { return 1 }
        return fd.grams == 0 ? 1 : fd.grams / 100
    }

    private func recommendations(remK: Double, needProtein: Bool) -> [Rec] {
        var scored: [(rec: Rec, score: Double)] = []
        for fd in Seed.foods {
            let sc = scale(fd)
            let kcal = (fd.vals["kcal"] ?? 0) * sc
            let prot = (fd.vals["p"] ?? 0) * sc
            if kcal < 20 || kcal > remK * 1.1 { continue }
            var score: Double = prot / max(1, kcal) * (needProtein ? 30 : 8)
            if needProtein {
                score += prot / max(60, kcal) * 100
            } else {
                score += 1 - abs(kcal - remK * 0.4) / max(1, remK)
            }
            scored.append((Rec(food: fd, kcal: Int(kcal), prot: Int(prot)), score))
        }
        scored.sort { $0.score > $1.score }
        return scored.prefix(6).map { $0.rec }
    }

    var body: some View {
        let s = store.state
        let key = Clock.key(date)
        let t = Engine.dayTotals(s, key)
        let mt = Engine.macroTargets(s)
        let remK = mt.kcal - t.kcal
        let remP = mt.protein - t.p
        let needProtein = remP > remK * 0.3 / 4
        let recs = recommendations(remK: remK, needProtein: needProtein)
        let picks = needProtein ? "Protein-dense picks:" : "Options that fit:"
        let header = "You have \(Int(remK)) kcal and \(Int(max(0, remP))) g protein left. " + picks
        return NavigationStack {
            List {
                if remK < 60 {
                    Text("You're basically at your calorie target for the day. Nice.").foregroundStyle(Color.calMuted)
                } else {
                    Section { Text(header).font(.footnote).foregroundStyle(Color.calMuted) }
                    ForEach(recs) { rec in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(rec.food.n)
                                Text(rec.subtitle).font(.caption).foregroundStyle(Color.calFaint)
                            }
                            Spacer()
                            Button("Add") { add(rec.food) }.buttonStyle(.borderedProminent).tint(.calAccent)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Suggested foods").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
    private func add(_ fd: FoodDef) {
        let scale = fd.unit == "ea" ? 1.0 : (fd.grams == 0 ? 1 : fd.grams / 100)
        var micros: [String: Double] = [:]; for k in Nutrient.microKeys { micros[k] = (fd.vals[k] ?? 0) * scale }
        store.addFood(FoodEntry(name: fd.n, kcal: ((fd.vals["kcal"] ?? 0) * scale).rounded(),
            p: (fd.vals["p"] ?? 0) * scale, c: (fd.vals["c"] ?? 0) * scale, f: (fd.vals["f"] ?? 0) * scale,
            micros: micros, qtyLabel: fd.unit == "ea" ? "" : "\(Int(fd.grams))g", meal: Meal.now().rawValue), on: date)
        Haptic.success()
    }
}
