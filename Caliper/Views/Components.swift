import SwiftUI

// MARK: - Calorie ring (hero)
struct CalorieRing: View {
    var value: Double, target: Double
    var body: some View {
        let frac = target > 0 ? min(1, value / target) : 0
        let over = value > target
        ZStack {
            Circle().stroke(Color.calSurface2, lineWidth: 14)
            Circle().trim(from: 0, to: frac)
                .stroke(over ? AnyShapeStyle(Color.calOver) : AnyShapeStyle(LinearGradient.calFlame),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: frac)
            VStack(spacing: 1) {
                Text("\(Int(abs((target - value).rounded())))")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .contentTransition(.numericText())
                Text(over ? "OVER" : "LEFT").font(.system(size: 11, weight: .bold)).tracking(1.5).foregroundStyle(Color.calFaint)
                Text("kcal").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.calFaint)
            }
        }
        .frame(width: 150, height: 150)
    }
}

// MARK: - Macro ring (small circular progress with label)
struct MacroRing: View {
    var name: String, now: Double, target: Double, color: Color
    var body: some View {
        let frac = target > 0 ? min(1, now / target) : 0
        let over = now > target * 1.05
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Color.calSurface2, lineWidth: 7)
                Circle().trim(from: 0, to: frac)
                    .stroke(over ? Color.calOver : color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.5), value: frac)
                VStack(spacing: 0) {
                    Text("\(Int(now))").font(.system(size: 15, weight: .heavy, design: .rounded))
                    Text("/\(Int(target))").font(.system(size: 9, weight: .semibold)).foregroundStyle(Color.calFaint)
                }
            }
            .frame(width: 60, height: 60)
            Text(name).font(.system(size: 11, weight: .bold)).foregroundStyle(Color.calMuted)
        }
        .frame(maxWidth: .infinity)
    }
}

struct MacroBar: View {
    var name: String, now: Double, target: Double, color: Color
    var body: some View {
        let pct = target > 0 ? min(1, now / target) : 0
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(name).font(.system(size: 12, weight: .bold)).foregroundStyle(Color.calMuted)
                Spacer()
                Text("\(Int(target > 0 ? now / target * 100 : 0))%").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.calFaint)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.calSurface2)
                    Capsule().fill(now > target * 1.05 ? Color.calOver : color).frame(width: g.size.width * pct)
                }
            }.frame(height: 7)
            HStack(spacing: 3) {
                Text("\(Int(now))").font(.system(size: 13, weight: .bold))
                Text("/ \(Int(target)) g").font(.system(size: 13)).foregroundStyle(Color.calFaint)
            }
        }
    }
}

struct MicroRow: View {
    var label: String, value: Double, unit: String, target: Double?, maxv: Double?
    var body: some View {
        let (pct, color, text): (Double, Color, String) = {
            if let mx = maxv, target == nil {
                return (min(1, value / mx), value > mx ? .calOver : .calGood, "\(Int(value)) / \(Int(mx)) \(unit)")
            } else if let t = target {
                return (min(1, value / t), value < t * 0.5 ? .calWarn : .calAccent, "\(Int(value)) / \(Int(t)) \(unit)")
            }
            return (0, .calAccent, "\(Int(value)) \(unit)")
        }()
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 12.5, weight: .semibold))
                Spacer()
                Text(text).font(.system(size: 12)).foregroundStyle(Color.calMuted)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.calSurface2)
                    Capsule().fill(color).frame(width: g.size.width * pct)
                }
            }.frame(height: 6)
        }
    }
}

struct StatTile: View {
    var label: String, value: String, sub: String; var onTap: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.calMuted)
            Text(value).font(.system(size: 25, weight: .heavy, design: .rounded))
            Text(sub).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.calFaint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .calCard()
        .onTapGesture { onTap?() }
    }
}

// MARK: - Weekly adherence dot strip
struct WeekStrip: View {
    let dots: [(key: String, logged: Bool, isToday: Bool)]
    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(dots.enumerated()), id: \.offset) { _, d in
                let label = String(Clock.date(d.key).formatted(.dateTime.weekday(.narrow)))
                VStack(spacing: 4) {
                    ZStack {
                        Circle()
                            .fill(d.logged ? AnyShapeStyle(LinearGradient.calFlame) : AnyShapeStyle(Color.calSurface2))
                            .frame(width: 26, height: 26)
                        if d.logged {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(.black)
                        }
                        if d.isToday {
                            Circle().stroke(Color.calAccent, lineWidth: 2).frame(width: 30, height: 30)
                        }
                    }
                    Text(label).font(.system(size: 10, weight: .bold)).foregroundStyle(Color.calFaint)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - Compact horizontal progress bar
struct ThinBar: View {
    var pct: Double, color: Color
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.calSurface2)
                Capsule().fill(color).frame(width: g.size.width * min(1, max(0, pct)))
            }
        }.frame(height: 6)
    }
}
