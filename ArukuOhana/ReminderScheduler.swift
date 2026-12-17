import Foundation
import UserNotifications

/// 毎日決まった時刻の「お水の時間」のお知らせ
/// 結果は必ずメインスレッドで返す
final class ReminderScheduler {
    private let center = UNUserNotificationCenter.current()
    private let id = "daily-water"

    func set(on: Bool, hour: Int, minute: Int, _ done: @escaping (Bool) -> Void) {
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard on else { done(true); return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted { self.schedule(hour: hour, minute: minute) }
                done(granted)
            }
        }
    }

    private func schedule(hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = "お水の時間です"
        content.body = "今日歩いたぶんのお水を、お花にあげましょう。"
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
