import SwiftUI

struct CalorieRing: View {
    var value: Double, target: Double
    var body: some View {
        let frac = target > 0 ? min(1, value / target) : 0
        let over = value > target
        ZStack {
            Circle().stroke(Color.calSurface2, lineWidth: 13)
            Circle().trim(from: 0, to: frac)
                .stroke(over ? AnyShapeStyle(Color.calOver)
                             : AnyShapeStyle(LinearGradient(colors: [.calAccent, .calAccent2], startPoint: .topLeading, endPoint: .bottomTrailing)),
                        style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(Int(abs((target - value).rounded())))")
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                Text(over ? "OVER" : "LEFT").font(.system(size: 11, weight: .bold)).tracking(1).foregroundStyle(Color.calFaint)
            }
        }
        .frame(width: 128, height: 128)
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
