import WidgetKit
import SwiftUI

struct CaliperEntry: TimelineEntry {
    let date: Date
    let snap: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> CaliperEntry { CaliperEntry(date: Date(), snap: sample) }
    func getSnapshot(in context: Context, completion: @escaping (CaliperEntry) -> Void) {
        completion(CaliperEntry(date: Date(), snap: SharedStore.read() ?? sample))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<CaliperEntry>) -> Void) {
        let entry = CaliperEntry(date: Date(), snap: SharedStore.read())
        // refresh in an hour; the app also reloads the timeline whenever data changes.
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600))))
    }
    private var sample: WidgetSnapshot {
        WidgetSnapshot(date: "", kcalTarget: 2922, kcalFood: 1850, proteinNow: 120, proteinTarget: 183,
            workoutName: "Pull", nextExercise: "Wide grip lat pulldown", nextExerciseMeta: "3 × 6–10 · Back", updated: Date())
    }
}

struct CaliperWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: CaliperEntry

    private let bg = Color(hex: 0x0A0908), ink = Color(hex: 0xF6F1EA), accent = Color(hex: 0xFF6A1A), muted = Color(hex: 0x9A9088)

    var body: some View {
        let s = entry.snap
        ZStack {
            bg
            if family == .systemSmall { small(s) } else { medium(s) }
        }
        .foregroundStyle(ink)
    }

    private func resting(_ s: WidgetSnapshot?) -> Date? {
        guard let end = s?.restEndDate, end > Date() else { return nil }
        return end
    }
    private var brand: some View {
        HStack(spacing: 5) { Circle().stroke(accent, lineWidth: 2).frame(width: 12, height: 12)
            Text("Caliper").font(.system(size: 12, weight: .heavy)) }
    }

    private func small(_ s: WidgetSnapshot?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            brand
            Spacer()
            if let end = resting(s) {
                Text("REST").font(.system(size: 11, weight: .heavy)).tracking(1).foregroundStyle(muted)
                Text(timerInterval: Date()...end, countsDown: true)
                    .font(.system(size: 34, weight: .heavy, design: .rounded)).monospacedDigit().foregroundStyle(accent)
                Text(s?.nextExercise.isEmpty == false ? s!.nextExercise : "then next set")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(muted).lineLimit(1)
            } else {
                Text("\(max(0, (s?.kcalLeft ?? 0)))").font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(accent)
                Text("kcal left").font(.system(size: 11, weight: .semibold)).foregroundStyle(muted)
                Divider().background(Color(hex: 0x2A241F))
                Text(s?.nextExercise.isEmpty == false ? "Next: \(s!.nextExercise)" : (s?.workoutName ?? "—"))
                    .font(.system(size: 11, weight: .semibold)).lineLimit(2)
            }
        }.padding(12)
    }

    private func medium(_ s: WidgetSnapshot?) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                brand
                Spacer()
                Text("\(max(0, (s?.kcalLeft ?? 0)))").font(.system(size: 34, weight: .heavy, design: .rounded)).foregroundStyle(accent)
                Text("kcal left · \(s?.proteinNow ?? 0)/\(s?.proteinTarget ?? 0)g protein").font(.system(size: 11, weight: .semibold)).foregroundStyle(muted)
            }
            Divider().background(Color(hex: 0x2A241F))
            VStack(alignment: .leading, spacing: 4) {
                if let end = resting(s) {
                    Text("RESTING").font(.system(size: 11, weight: .heavy)).foregroundStyle(accent)
                    Text(timerInterval: Date()...end, countsDown: true)
                        .font(.system(size: 30, weight: .heavy, design: .rounded)).monospacedDigit()
                    Text(s?.nextExercise.isEmpty == false ? "Next: \(s!.nextExercise)" : "Next set up")
                        .font(.system(size: 11)).foregroundStyle(muted).lineLimit(2)
                } else {
                    Text(s?.workoutName.uppercased() ?? "REST").font(.system(size: 11, weight: .heavy)).foregroundStyle(accent)
                    if let s, !s.nextExercise.isEmpty {
                        Text(s.nextExercise).font(.system(size: 14, weight: .bold)).lineLimit(2)
                        Text(s.nextExerciseMeta).font(.system(size: 11)).foregroundStyle(muted)
                    } else {
                        Text("No training today").font(.system(size: 14, weight: .bold))
                    }
                }
                Spacer()
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.padding(14)
    }
}

struct CaliperWidget: Widget {
    let kind = "CaliperWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            CaliperWidgetView(entry: entry).containerBackground(Color(hex: 0x0A0908), for: .widget)
        }
        .configurationDisplayName("Caliper")
        .description("Calories left today and your next exercise.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct CaliperWidgetBundle: WidgetBundle {
    var body: some Widget { CaliperWidget() }
}

// Local copy of the hex color init (widget target doesn't include Theme.swift).
private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}
