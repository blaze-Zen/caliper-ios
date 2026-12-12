import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var showAdd = false
    @State private var editEntry: FoodEntry? = nil
    @State private var showRecs = false

    private var s: AppState { store.state }
    private var dayKey: String { Clock.key(store.viewDate) }
    private var streak: Int { Engine.loggingStreak(s) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 13) {
                    dateBar
                    energyCard
                    microCard
                    logCard
                    HStack(spacing: 10) {
                        Button { showAdd = true } label: {
                            Text("+ Add food").frame(maxWidth: .infinity).padding(15)
                                .background(Color.calAccent).foregroundStyle(.black).font(.system(size: 16, weight: .heavy))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                        Button { showRecs = true } label: {
                            Text("Suggest").padding(.horizontal, 18).padding(.vertical, 15)
                                .background(Color.calSurface).foregroundStyle(Color.calInk).font(.system(size: 16, weight: .bold))
                                .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.calLine))
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                        }
                    }
                }.padding(16)
            }
            .background(Color.calBG)
            .navigationTitle("Caliper")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showAdd) { AddFoodView(date: store.viewDate) }
        .sheet(item: $editEntry) { e in AddFoodView(date: store.viewDate, editing: e) }
        .sheet(isPresented: $showRecs) { RecommendView(date: store.viewDate) }
    }

    private var dateBar: some View {
        HStack {
            Button { store.viewDate = Clock.addDays(store.viewDate, -1) } label: { Image(systemName: "chevron.left") }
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
            Button { store.viewDate = Clock.addDays(store.viewDate, 1) } label: { Image(systemName: "chevron.right") }
                .disabled(Calendar.current.isDateInToday(store.viewDate))
        }.foregroundStyle(Color.calMuted)
    }

    private var energyCard: some View {
        let t = Engine.dayTotals(s, dayKey)
        let mt = Engine.macroTargets(s)
        let net = Engine.netCarb(t)
        return VStack(spacing: 15) {
            HStack(spacing: 18) {
                CalorieRing(value: t.kcal, target: mt.kcal)
                VStack(spacing: 0) {
                    rowKV("Target", "\(Int(mt.kcal))")
                    rowKV("Food", "\(Int(t.kcal.rounded()))")
                    rowKV("Burned (est)", "~\(Engine.sessionBurn(s, dayKey))")
                    rowKV("Remaining", "\(Int((mt.kcal - t.kcal).rounded()))", over: t.kcal > mt.kcal)
                }
            }
            HStack(spacing: 12) {
                MacroBar(name: "Protein", now: t.p, target: mt.protein, color: .calAccent)
                MacroBar(name: "Net carbs", now: net, target: mt.carbs, color: .calCarb)
                MacroBar(name: "Fat", now: t.f, target: mt.fat, color: .calFat)
            }
        }.calCard()
    }
    private func rowKV(_ k: String, _ v: String, over: Bool = false) -> some View {
        HStack {
            Text(k).font(.system(size: 13)).foregroundStyle(Color.calMuted)
            Spacer()
            Text(v).font(.system(size: 15, weight: .bold)).foregroundStyle(over ? Color.calOver : Color.calInk)
        }
        .padding(.vertical, 5)
        .overlay(Divider().background(Color.calLine), alignment: .bottom)
    }

    private var microCard: some View {
        let t = Engine.dayTotals(s, dayKey)
        let cols = [GridItem(.flexible()), GridItem(.flexible())]
        return VStack(alignment: .leading, spacing: 11) {
            SectionHeader(title: "Micronutrients")
            // water
            let wd = s.water[dayKey] ?? 0
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack { Text("Water").font(.system(size: 12.5, weight: .semibold)); Spacer()
                        Text("\(Int(wd)) / \(Int(s.waterTarget)) ml").font(.system(size: 12)).foregroundStyle(Color.calMuted) }
                    GeometryReader { g in ZStack(alignment: .leading) {
                        Capsule().fill(Color.calSurface2)
                        Capsule().fill(Color.calCarb).frame(width: g.size.width * min(1, wd / s.waterTarget)) } }.frame(height: 6)
                }
                Button("+250") { store.state.water[dayKey, default: 0] += 250; store.save() }
                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Color.calSurface2).clipShape(Capsule())
                Button("−") { store.state.water[dayKey] = max(0, (store.state.water[dayKey] ?? 0) - 250); store.save() }
                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.calSurface2).clipShape(Capsule())
            }
            LazyVGrid(columns: cols, alignment: .leading, spacing: 11) {
                ForEach(Nutrient.micros, id: \.k) { m in
                    MicroRow(label: m.label, value: t.micros[m.k] ?? 0, unit: m.unit,
                             target: s.microTargets[m.k], maxv: s.microTargets[m.k + "_max"] ?? m.max)
                }
            }
        }.calCard()
    }

    private var logCard: some View {
        let entries = Engine.dayEntries(s, dayKey)
        return VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: "Food log").padding(.bottom, 8)
            if entries.isEmpty {
                VStack(spacing: 14) {
                    Text("Nothing logged yet.\nAdd food or tap Suggest.").multilineTextAlignment(.center)
                        .font(.system(size: 14)).foregroundStyle(Color.calFaint)
                    if Engine.previousLoggedDay(s, before: dayKey) != nil {
                        Button { store.copyPreviousDay(to: store.viewDate) } label: {
                            Label("Copy my last logged day", systemImage: "doc.on.doc")
                                .font(.system(size: 14, weight: .bold)).foregroundStyle(Color.calInk)
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.calLine))
                        }
                    }
                }.frame(maxWidth: .infinity).padding(.vertical, 22)
            } else {
                ForEach(entries) { e in
                    Button { editEntry = e } label: {
                        HStack(spacing: 12) {
                            if let d = e.photoData, let ui = UIImage(data: d) {
                                Image(uiImage: ui).resizable().scaledToFill().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 9))
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(e.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.calInk).lineLimit(1)
                                Text("\(Int(e.p))P · \(Int(e.c - (e.micros["fiber"] ?? 0)))C · \(Int(e.f))F\(e.qtyLabel.isEmpty ? "" : " · \(e.qtyLabel)")")
                                    .font(.system(size: 12)).foregroundStyle(Color.calFaint)
                            }
                            Spacer()
                            Text("\(Int(e.kcal)) ").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.calInk)
                            + Text("kcal").font(.system(size: 11)).foregroundStyle(Color.calFaint)
                        }.padding(.vertical, 11)
                    }
                    .overlay(Divider().background(Color.calLine), alignment: .bottom)
                }
            }
        }.calCard()
    }
}
