import SwiftUI
import Charts

struct TrendsView: View {
    @EnvironmentObject var store: Store
    @State private var showWeigh = false
    @State private var range = 30
    private var s: AppState { store.state }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 13) {
                    HStack(spacing: 12) {
                        StatTile(label: "Weight",
                                 value: weightStr, sub: s.weights.count > 1 ? "trend · \(s.weights.count) logs" : "tap to log") { showWeigh = true }
                        StatTile(label: "Maintenance today", value: "\(Int(Engine.maintenance(s).kcal))",
                                 sub: Engine.maintenance(s).ok ? "kcal · \(Engine.maintenance(s).conf) conf" : "kcal · estimate")
                    }
                    coachCard
                    weightChartCard
                    maintChartCard
                    HStack(spacing: 12) {
                        StatTile(label: "Avg intake · 7d", value: intake7, sub: "kcal / day")
                        StatTile(label: "Weekly change", value: rateStr, sub: "\(Engine.wUnit(s))/wk trend")
                    }
                }.padding(16)
            }
            .background(Color.calBG)
            .navigationTitle("Trends").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showWeigh) { WeighInView() }
    }

    private var weightStr: String {
        guard let w = Engine.weightSeries(s).last?.trend else { return "—" }
        return String(format: "%.1f", Engine.wDisp(s, w)) + " " + Engine.wUnit(s)
    }
    private var intake7: String { Engine.intakeAvg(s, 7).map { "\(Int($0))" } ?? "—" }
    private var rateStr: String {
        guard let wr = Engine.weeklyRate(s, 28) else { return "—" }
        let r = Engine.wDisp(s, wr.rate); return (r > 0 ? "+" : "") + String(format: "%.2f", r)
    }

    private var coachCard: some View {
        let c = Engine.coach(s)
        let color: Color = c.state == "ok" ? .calGood : c.state == "bad" ? .calOver : c.state == "warn" ? .calWarn : .calMuted
        return VStack(alignment: .leading, spacing: 6) {
            Text(c.verdict.uppercased()).font(.system(size: 12, weight: .heavy)).tracking(0.5)
                .padding(.horizontal, 11).padding(.vertical, 4).background(color.opacity(0.2)).foregroundStyle(color).clipShape(Capsule())
            Text(c.title).font(.system(size: 17, weight: .heavy))
            Text(c.msg).font(.system(size: 14)).foregroundStyle(Color.calInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).background(Color.calAccent.opacity(0.1))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.calAccent, lineWidth: 1)).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var weightChartCard: some View {
        var ws = Engine.weightSeries(s)
        if let last = ws.last?.date { ws = ws.filter { Clock.days($0.date, last) <= range } }
        let goalRate = s.goal.ratePerWeekKg
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Weight trend")
                Picker("", selection: $range) { Text("30d").tag(30); Text("90d").tag(90); Text("All").tag(9999) }
                    .pickerStyle(.segmented).frame(width: 150)
            }
            if ws.isEmpty {
                Text("Log your weight to see the trend.").font(.footnote).foregroundStyle(Color.calFaint).frame(maxWidth: .infinity).padding(.vertical, 30)
            } else {
                Chart {
                    ForEach(ws, id: \.date) { p in
                        PointMark(x: .value("Date", Clock.date(p.date)), y: .value("kg", Engine.wDisp(s, p.kg)))
                            .foregroundStyle(Color.calFaint.opacity(0.5)).symbolSize(26)
                    }
                    ForEach(ws, id: \.date) { p in
                        LineMark(x: .value("Date", Clock.date(p.date)), y: .value("trend", Engine.wDisp(s, p.trend)), series: .value("s", "trend"))
                            .foregroundStyle(Color.calAccent).lineStyle(.init(lineWidth: 2.5))
                    }
                    if let first = ws.first, goalRate != 0 {
                        let endDays = Clock.days(first.date, ws.last!.date)
                        LineMark(x: .value("Date", Clock.date(first.date)), y: .value("goal", Engine.wDisp(s, first.trend)), series: .value("s", "goal"))
                        LineMark(x: .value("Date", Clock.date(ws.last!.date)), y: .value("goal", Engine.wDisp(s, first.trend + goalRate * Double(endDays) / 7)), series: .value("s", "goal"))
                    }
                }
                .chartForegroundStyleScale(["trend": Color.calAccent, "goal": Color.calAccent.opacity(0.4)])
                .chartLegend(.hidden)
                .frame(height: 180)
            }
        }.calCard()
    }

    private var maintChartCard: some View {
        var rows: [(d: Date, kcal: Double, maint: Double)] = []
        for i in stride(from: 13, through: 0, by: -1) {
            let d = Clock.addDays(Date(), -i), k = Clock.key(d)
            rows.append((d, Engine.dayTotals(s, k).kcal, Engine.maintenance(s, upto: k).kcal))
        }
        let any = rows.contains { $0.kcal > 0 }
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Maintenance & intake")
            if !any {
                Text("Log food to see intake vs maintenance.").font(.footnote).foregroundStyle(Color.calFaint).frame(maxWidth: .infinity).padding(.vertical, 26)
            } else {
                Chart {
                    ForEach(rows, id: \.d) { r in
                        if r.kcal > 0 {
                            BarMark(x: .value("Day", r.d, unit: .day), y: .value("Intake", r.kcal)).foregroundStyle(Color.calAccent.opacity(0.85))
                        }
                        LineMark(x: .value("Day", r.d, unit: .day), y: .value("Maintenance", r.maint)).foregroundStyle(Color.calCarb).lineStyle(.init(lineWidth: 2))
                    }
                }.frame(height: 150)
            }
        }.calCard()
    }
}

struct WeighInView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var weight = ""
    @State private var bf = ""
    var body: some View {
        let s = store.state
        NavigationStack {
            Form {
                Section("Today") {
                    HStack { Text("Weight (\(Engine.wUnit(s)))"); Spacer(); TextField("0", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100) }
                    HStack { Text("Body fat %"); Spacer(); TextField("optional", text: $bf).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 100) }
                }
                Section { Text("Weigh in at a consistent time — morning after the bathroom is best. The trend, not any single day, is what matters.").font(.footnote).foregroundStyle(Color.calMuted) }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Log weight").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let v = Double(weight) else { return }
                        store.logWeight(kg: Engine.wToKg(s, v), bf: Double(bf))
                        Task { await HealthKitService.shared.saveWeight(kg: Engine.wToKg(store.state, v)) }
                        dismiss()
                    }.bold()
                }
            }
        }
    }
}
