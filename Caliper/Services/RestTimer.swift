import Foundation
import SwiftUI
import UserNotifications
import AudioToolbox

@MainActor
final class RestTimer: ObservableObject {
    @Published var remaining: Int = 0
    @Published var active: Bool = false
    @Published var label: String = ""
    private var total: Int = 0
    private var timer: Timer?
    private var endDate: Date?

    var display: String {
        let r = max(0, remaining)
        return "\(r / 60):\(String(format: "%02d", r % 60))"
    }

    func start(seconds: Int, label: String) {
        self.label = "after \(label)"
        total = seconds; remaining = seconds; active = true
        endDate = Date().addingTimeInterval(TimeInterval(seconds))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        scheduleNotification(in: seconds)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }
    private func tick() {
        guard let end = endDate else { return }
        remaining = Int(ceil(end.timeIntervalSinceNow))
        if remaining <= 0 {
            remaining = 0
            timer?.invalidate(); timer = nil
            AudioServicesPlaySystemSound(1013)                 // short beep
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in self?.active = false }
        }
    }
    func add(_ s: Int) { total += s; endDate = endDate?.addingTimeInterval(TimeInterval(s)); scheduleNotification(in: remaining + s) }
    func stop() { timer?.invalidate(); timer = nil; active = false; Notifications.cancelRest() }

    private func scheduleNotification(in seconds: Int) {
        Notifications.cancelRest()
        guard seconds > 0 else { return }
        let c = UNMutableNotificationContent()
        c.title = "Rest over"; c.body = "Time for your next set."; c.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: Notifications.restID, content: c, trigger: trigger))
    }
}

enum Notifications {
    static let restID = "caliper.rest"
    static func requestAuth() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }
    static func cancelRest() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [restID])
    }
}
