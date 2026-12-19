import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var editEntry: FoodEntry? = nil
    @State private var addMeal: Meal? = nil
    @State private var showAdd = false
    @State private var showQuick = false
    @State private var showRecs = false
    @State private var showMicros = false

    private var s: AppState { store.state }
    private var dayKey: String { Clock.key(store.viewDate) }
    private var streak: Int { Engine.loggingStreak(s) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 13) {
                    dateBar
                    energyCard
                    weekCard
                    ForEach(Meal.allCases) { mealCard($0) }
                    microCard
                    HStack(spacing: 10) {
                        PrimaryButton(title: "Add food", icon: "plus") { showAdd = true }
                        SecondaryButton(title: "Suggest", icon: "sparkles") { showRecs = true }
                    }
                }.padding(16)
            }
            .background(Color.calBG)
            .navigationTitle("Caliper")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showAdd = true } label: { Label("Add food", systemImage: "magnifyingglass") }
                        Button { showQuick = true } label: { Label("Quick add calories", systemImage: "bolt.fill") }
                        Button { showRecs = true } label: { Label("Suggest foods", systemImage: "sparkles") }
                    } label: { Image(systemName: "plus.circle.fill").font(.system(size: 18)) }
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddFoodView(date: store.viewDate) }
        .sheet(isPresented: $showQuick) { QuickAddView(date: store.viewDate) }
        .sheet(item: $addMeal) { m in AddFoodView(date: store.viewDate, initialMeal: m) }
        .sheet(item: $editEntry) { e in AddFoodView(date: store.viewDate, editing: e) }
        .sheet(isPresented: $showRecs) { RecommendView(date: store.viewDate) }
    }

    // MARK: date bar
    private var dateBar: some View {
        HStack {
            Button { Haptic.tap(); store.viewDate = Clock.addDays(store.viewDate, -1) } label: { Image(systemName: "chevron.left") }
            Spacer()
            VStack(spacing: 2) {
                Text(Calendar.current.isDateInToday(store.viewDate) ? "Today" : store.viewDate.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                Text(store.viewDate.formatted(.dateTime.month().day())).font(.caption).foregroundStyle(Color.calFaint)
                if streak >= 2 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill").font(.system(size: 10))
                        Text("\(streak)-day streak").font(.system(size: 11, weight: .bold))
                    }.foregroundStyle(Color.calAccent)
                }
            }
            Spacer()
            Button { Haptic.tap(); store.viewDate = Clock.addDays(store.viewDate, 1) } label: { Image(systemName: "chevron.right") }
                .disabled(Calendar.current.isDateInToday(store.viewDate))
        }.foregroundStyle(Color.calMuted)
    }

    // MARK: energy hero
    private var energyCard: some View {
        let t = Engine.dayTotals(s, dayKey)
        let mt = Engine.macroTargets(s)
        let net = Engine.netCarb(t)
        return VStack(spacing: 16) {
            HStack(spacing: 18) {
                CalorieRing(value: t.kcal, target: mt.kcal)
                VStack(spacing: 0) {
                    rowKV("Target", "\(Int(mt.kcal))")
                    rowKV("Eaten", "\(Int(t.kcal.rounded()))")
                    rowKV("Burned", "~\(Engine.sessionBurn(s, dayKey))")
                    rowKV("Remaining", "\(Int((mt.kcal - t.kcal).rounded()))", over: t.kcal > mt.kcal)
                }
            }
            Divider().background(Color.calLine)
            HStack(spacing: 10) {
                MacroRing(name: "Protein", now: t.p, target: mt.protein, color: .calProtein)
                MacroRing(name: "Net carb", now: net, target: mt.carbs, color: .calCarb)
                MacroRing(name: "Fat", now: t.f, target: mt.fat, color: .calFat)
            }
        }.calCard()
    }
    private func rowKV(_ k: String, _ v: String, over: Bool = false) -> some View {
        HStack {
            Text(k).font(.system(size: 13)).foregroundStyle(Color.calMuted)
            Spacer()
            Text(v).font(.system(size: 16, weight: .bold)).foregroundStyle(over ? Color.calOver : Color.calInk)
        }
        .padding(.vertical, 5)
        .overlay(Divider().background(Color.calLine), alignment: .bottom)
    }

    // MARK: weekly adherence
    private var weekCard: some View {
        let adh = Int((Engine.adherence(s, days: 7) * 100).rounded())
        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                SectionHeader(title: "This week")
                Spacer()
                Text("\(adh)% logged").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.calAccent)
            }
            WeekStrip(dots: Engine.weekDots(s, days: 7))
        }.calCard()
    }

    // MARK: meal cards
    private func mealCard(_ meal: Meal) -> some View {
        let entries = Engine.dayEntries(s, dayKey).filter { Meal.from($0.meal) == meal }
        let mt = Engine.mealTotals(entries)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: meal.icon).font(.system(size: 14)).foregroundStyle(Color.calAccent)
                Text(meal.label).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.calInk)
                Spacer()
                if mt.kcal > 0 {
                    Text("\(Int(mt.kcal.rounded())) kcal").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calMuted)
                }
                Button { Haptic.tap(); addMeal = meal } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundStyle(Color.calAccent)
                }
            }
            .padding(.bottom, entries.isEmpty ? 0 : 6)
            if entries.isEmpty {
                Text("No items").font(.system(size: 12)).foregroundStyle(Color.calFaint).padding(.top, 6)
            } else {
                ForEach(entries) { e in entryRow(e) }
            }
        }.calCard()
    }

    private func entryRow(_ e: FoodEntry) -> some View {
        Button { Haptic.tap(); editEntry = e } label: {
            HStack(spacing: 12) {
                if let d = e.photoData, let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 9))
                }
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Text(e.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.calInk).lineLimit(1)
                        if e.aiEstimated == true {
                            Text("AI").font(.system(size: 9, weight: .heavy)).foregroundStyle(Color.calAccent)
                                .padding(.horizontal, 5).padding(.vertical, 1.5)
                                .background(Color.calAccent.opacity(0.16)).clipShape(Capsule())
                        }
                    }
                    Text("\(Int(e.p))P · \(Int(e.c - (e.micros["fiber"] ?? 0)))C · \(Int(e.f))F\(e.qtyLabel.isEmpty ? "" : " · \(e.qtyLabel)")")
                        .font(.system(size: 12)).foregroundStyle(Color.calFaint)
                }
                Spacer()
                Text("\(Int(e.kcal)) ").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.calInk)
                + Text("kcal").font(.system(size: 11)).foregroundStyle(Color.calFaint)
            }.padding(.vertical, 9)
        }
        .overlay(Divider().background(Color.calLine), alignment: .bottom)
    }

    private var creatineRow: some View {
        let taken = store.creatineTaken(dayKey)
        return HStack(spacing: 10) {
            Image(systemName: "pills.fill").font(.system(size: 13)).foregroundStyle(Color.calAccent)
            Text("Creatine").font(.system(size: 12.5, weight: .semibold))
            Spacer()
            Button { Haptic.tap(); store.toggleCreatine(dayKey) } label: {
                HStack(spacing: 5) {
                    Image(systemName: taken ? "checkmark.circle.fill" : "circle")
                    Text(taken ? "Taken" : "Log").font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(taken ? Color.calGood : Color.calMuted)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Color.calSurface2).clipShape(Capsule())
            }
        }
    }

    // MARK: micros (collapsible)
    private var microCard: some View {
        let t = Engine.dayTotals(s, dayKey)
        let cols = [GridItem(.flexible()), GridItem(.flexible())]
        let wd = s.water[dayKey] ?? 0
        return VStack(alignment: .leading, spacing: 11) {
            Button { withAnimation { showMicros.toggle() } } label: {
                HStack {
                    SectionHeader(title: "Micronutrients & water")
                    Image(systemName: showMicros ? "chevron.up" : "chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.calMuted)
                }
            }
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack { Text("Water").font(.system(size: 12.5, weight: .semibold)); Spacer()
                        Text("\(Int(wd)) / \(Int(s.waterTarget)) ml").font(.system(size: 12)).foregroundStyle(Color.calMuted) }
                    ThinBar(pct: wd / s.waterTarget, color: .calCarb)
                }
                Button("+250") { Haptic.tap(); store.state.water[dayKey, default: 0] += 250; store.save() }
                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Color.calSurface2).clipShape(Capsule())
                Button("−") { Haptic.tap(); store.state.water[dayKey] = max(0, (store.state.water[dayKey] ?? 0) - 250); store.save() }
                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.calSurface2).clipShape(Capsule())
            }
            creatineRow
            if showMicros {
                LazyVGrid(columns: cols, alignment: .leading, spacing: 11) {
                    ForEach(Nutrient.micros, id: \.k) { m in
                        MicroRow(label: m.label, value: t.micros[m.k] ?? 0, unit: m.unit,
                                 target: s.microTargets[m.k], maxv: s.microTargets[m.k + "_max"] ?? m.max)
                    }
                }
                if Engine.dayEntries(s, dayKey).contains(where: { $0.aiEstimated == true }) {
                    HStack(spacing: 5) {
                        Image(systemName: "sparkles").font(.system(size: 10))
                        Text("Some values are AI-estimated from photos and are approximate.")
                    }
                    .font(.system(size: 11)).foregroundStyle(Color.calFaint)
                    .padding(.top, 2)
                }
            }
        }.calCard()
    }
}
