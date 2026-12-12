import SwiftUI

struct TrainView: View {
    @EnvironmentObject var store: Store
    @StateObject private var rest = RestTimer()
    @State private var openEx: String? = nil
    @State private var swapFor: String? = nil
    @State private var showHistory = false

    private var s: AppState { store.state }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 13) {
                        dateBar
                        if let plan = Engine.dayPlan(store.viewDate), plan.type == "train" {
                            header(plan)
                            ForEach(plan.ex, id: \.exId) { pe in exerciseCard(pe) }
                        } else {
                            restDayCard
                        }
                        Button { showHistory = true } label: {
                            HStack { Text("Exercise history"); Spacer(); Image(systemName: "chevron.right") }
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.calInk).calCard()
                        }
                    }.padding(16)
                }
                .background(Color.calBG)
                .navigationTitle("Train").navigationBarTitleDisplayMode(.inline)

                if rest.active { RestBanner(rest: rest) }
            }
        }
        .sheet(isPresented: $showHistory) { HistoryView() }
        .sheet(item: Binding(get: { swapFor.map { IdentifiedString($0) } }, set: { swapFor = $0?.value })) { item in
            SwapView(exId: item.value)
        }
    }

    private var dateBar: some View {
        HStack {
            Button { store.viewDate = Clock.addDays(store.viewDate, -1) } label: { Image(systemName: "chevron.left") }
            Spacer()
            VStack {
                Text(Calendar.current.isDateInToday(store.viewDate) ? "Today" : store.viewDate.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                Text(store.viewDate.formatted(.dateTime.month().day())).font(.caption).foregroundStyle(Color.calFaint)
            }
            Spacer()
            Button { store.viewDate = Clock.addDays(store.viewDate, 1) } label: { Image(systemName: "chevron.right") }
                .disabled(Calendar.current.isDateInToday(store.viewDate))
        }.foregroundStyle(Color.calMuted)
    }

    private func header(_ plan: ProgramDay) -> some View {
        let key = Clock.key(store.viewDate)
        let done = s.workoutLog[key]?.entries ?? [:]
        let finished = plan.ex.filter { (done[$0.exId]?.count ?? 0) >= $0.sets }.count
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                VStack(alignment: .leading) {
                    Text(plan.name).font(.system(size: 26, weight: .heavy, design: .rounded))
                    Text("\(finished)/\(plan.ex.count) done · ~\(Engine.sessionBurn(s, key)) kcal").font(.caption).foregroundStyle(Color.calFaint)
                }
                Spacer()
                Text(plan.name.uppercased()).font(.system(size: 11, weight: .heavy)).padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color.calAccent.opacity(0.18)).foregroundStyle(Color.calAccent).clipShape(Capsule())
            }
        }.frame(maxWidth: .infinity, alignment: .leading).calCard()
    }

    private var restDayCard: some View {
        VStack(spacing: 10) {
            Text("Rest day").font(.system(size: 26, weight: .heavy, design: .rounded))
            Text("No training scheduled. Walk, stretch, hit your protein.").font(.subheadline).foregroundStyle(Color.calMuted)
        }.frame(maxWidth: .infinity).padding(.vertical, 24).calCard()
    }

    private func exerciseCard(_ pe: ProgramExercise) -> some View {
        let key = Clock.key(store.viewDate)
        let logged = s.workoutLog[key]?.entries[pe.exId] ?? []
        let rr = Engine.repRange(pe.exId)
        let sug = Engine.suggestedLoad(s, pe.exId, pe.startLb)
        let isDone = logged.count >= pe.sets
        let isOpen = openEx == pe.exId
        return VStack(spacing: 0) {
            Button { openEx = isOpen ? nil : pe.exId } label: {
                HStack(spacing: 12) {
                    Image(systemName: isDone ? "checkmark.square.fill" : "square")
                        .foregroundStyle(isDone ? Color.calGood : Color.calFaint).font(.system(size: 22))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Engine.exName(s, pe.exId)).font(.system(size: 15.5, weight: .bold)).foregroundStyle(Color.calInk)
                        Text("\(pe.sets) × \(rr.0)–\(rr.1) · \(Seed.exercise(pe.exId)?.muscle ?? "")").font(.system(size: 12.5)).foregroundStyle(Color.calMuted)
                    }
                    Spacer()
                    Text("\(logged.count)/\(pe.sets)").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.calAccent)
                }.padding(14)
            }
            if isOpen {
                VStack(alignment: .leading, spacing: 8) {
                    Text(hint(pe, rr: rr, sug: sug)).font(.system(size: 12)).foregroundStyle(Color.calMuted)
                        .padding(9).frame(maxWidth: .infinity, alignment: .leading).background(Color.calSurface2).clipShape(RoundedRectangle(cornerRadius: 9))
                    ForEach(0..<pe.sets, id: \.self) { i in
                        SetRow(exId: pe.exId, index: i, defaultWeight: Engine.ldDisp(s, logged.indices.contains(i) ? logged[i].w : sug),
                               defaultReps: logged.indices.contains(i) ? logged[i].reps : nil, done: logged.indices.contains(i)) { w, reps in
                            store.logSet(exId: pe.exId, index: i, weightLb: Engine.ldToLb(s, w), reps: reps)
                            let kind = Seed.exercise(pe.exId)?.kind ?? "isolation"
                            rest.start(seconds: kind == "compound" ? s.settings.restCompound : s.settings.restIso, label: Engine.exName(s, pe.exId))
                        }
                    }
                    Button("Swap exercise ↺") { swapFor = pe.exId }.font(.system(size: 12.5, weight: .bold)).foregroundStyle(Color.calAccent).padding(.top, 4)
                }.padding([.horizontal, .bottom], 14)
            }
        }
        .background(Color.calSurface).overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.calLine)).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func hint(_ pe: ProgramExercise, rr: (Int, Int), sug: Double) -> String {
        if let ls = Engine.lastSession(s, pe.exId) {
            let top = ls.sets.map { $0.w }.max() ?? pe.startLb
            let tr = ls.sets.filter { $0.w == top }.map { $0.reps }.max() ?? 0
            let u = Engine.ldUnit(s)
            return tr >= rr.1
                ? "Last: \(fmt(Engine.ldDisp(s, top)))\(u)×\(tr). Hit the top — try \(fmt(Engine.ldDisp(s, sug))) \(u) today."
                : "Last: \(fmt(Engine.ldDisp(s, top)))\(u)×\(tr). Aim for \(rr.1) reps, then add weight."
        }
        return "Start \(fmt(Engine.ldDisp(s, pe.startLb))) \(Engine.ldUnit(s)). Target \(rr.0)–\(rr.1) reps @ 1 RIR."
    }
    private func fmt(_ d: Double) -> String { (d.rounded() == d) ? String(Int(d)) : String(format: "%.1f", d) }
}

struct SetRow: View {
    let exId: String; let index: Int
    @State var defaultWeight: Double
    var defaultReps: Int?
    @State var done: Bool
    let onLog: (Double, Int) -> Void
    @EnvironmentObject var store: Store
    @State private var weight: String = ""
    @State private var reps: String = ""

    var body: some View {
        HStack(spacing: 9) {
            Text("\(index + 1)").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calFaint).frame(width: 18)
            TextField("", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(.center)
                .padding(9).background(Color.calBG).clipShape(RoundedRectangle(cornerRadius: 9)).frame(maxWidth: .infinity)
            Text(Engine.ldUnit(store.state)).font(.caption).foregroundStyle(Color.calFaint)
            TextField("reps", text: $reps).keyboardType(.numberPad).multilineTextAlignment(.center)
                .padding(9).background(Color.calBG).clipShape(RoundedRectangle(cornerRadius: 9)).frame(maxWidth: .infinity)
            Button(done ? "✓" : "Log") {
                guard let r = Int(reps), r > 0 else { return }
                onLog(Double(weight) ?? defaultWeight, r); done = true
            }
            .font(.system(size: 13, weight: .heavy)).padding(.horizontal, 13).padding(.vertical, 9)
            .background(done ? Color.calGood : Color.calAccent).foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .onAppear { weight = fmt(defaultWeight); if let r = defaultReps { reps = String(r) } }
    }
    private func fmt(_ d: Double) -> String { (d.rounded() == d) ? String(Int(d)) : String(format: "%.1f", d) }
}

struct RestBanner: View {
    @ObservedObject var rest: RestTimer
    var body: some View {
        HStack(spacing: 12) {
            Text(rest.display).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit().frame(minWidth: 62)
            VStack(alignment: .leading, spacing: 1) {
                Text(rest.remaining <= 0 ? "Rest done" : "Resting").font(.system(size: 14, weight: .bold))
                Text(rest.label).font(.system(size: 12)).opacity(0.8)
            }
            Spacer()
            Button("+30s") { rest.add(30) }.padding(8).background(Color.white.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 9))
            Button("Skip") { rest.stop() }.padding(8).background(Color.white.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.calBG)
        .padding(12).background(Color.calInk).clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 16).padding(.bottom, 8).shadow(radius: 10)
    }
}

struct SwapView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let exId: String
    var body: some View {
        let ex = Seed.exercise(exId)
        NavigationStack {
            List {
                Section { Text("Pick a replacement for the same muscle (\(ex?.muscle ?? "")). Rep targets and history carry over.").font(.footnote).foregroundStyle(Color.calMuted) }
                Button { store.state.swaps[exId] = nil; store.save(); dismiss() } label: {
                    HStack { Text("\(ex?.n ?? "") (original)"); Spacer(); if store.state.swaps[exId] == nil { Image(systemName: "checkmark").foregroundStyle(Color.calAccent) } }
                }
                ForEach(ex?.alts ?? [], id: \.self) { alt in
                    Button { store.state.swaps[exId] = alt; store.save(); dismiss() } label: {
                        HStack { Text(alt); Spacer(); if store.state.swaps[exId] == alt { Image(systemName: "checkmark").foregroundStyle(Color.calAccent) } }
                    }.foregroundStyle(Color.calInk)
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Swap exercise").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let s = store.state
        var byEx: [String: [(date: String, sets: [WorkoutSet])]] = [:]
        for d in s.workoutLog.keys.sorted(by: >) {
            for (id, sets) in s.workoutLog[d]?.entries ?? [:] where !sets.isEmpty { byEx[id, default: []].append((d, sets)) }
        }
        return NavigationStack {
            List {
                if byEx.isEmpty {
                    Text("No sessions yet. Log sets on a training day and they'll show here week over week.").foregroundStyle(Color.calMuted)
                }
                ForEach(byEx.keys.sorted(), id: \.self) { id in
                    Section(Engine.exName(s, id)) {
                        ForEach(Array((byEx[id] ?? []).prefix(6).enumerated()), id: \.offset) { _, sess in
                            HStack {
                                Text(Clock.date(sess.date).formatted(.dateTime.month().day())).font(.caption).foregroundStyle(Color.calFaint).frame(width: 50, alignment: .leading)
                                Text(sess.sets.map { "\(fmt(Engine.ldDisp(s, $0.w)))×\($0.reps)" }.joined(separator: ", ")).font(.system(size: 13))
                                Spacer()
                                Text("\(Int(Engine.ldDisp(s, sess.sets.reduce(0) { $0 + $1.w * Double($1.reps) }))) vol").font(.caption).foregroundStyle(Color.calFaint)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Color.calBG)
            .navigationTitle("Exercise history").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
    private func fmt(_ d: Double) -> String { (d.rounded() == d) ? String(Int(d)) : String(format: "%.1f", d) }
}

struct IdentifiedString: Identifiable { let value: String; var id: String { value }; init(_ v: String) { value = v } }
