import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()
    private let dailyReminderIdentifier = "com.starryskyehk.wenyanquest.dailyReminder"

    private init() {}

    @discardableResult
    func requestAndSchedule(hour: Int, minute: Int, enabled: Bool) async -> Bool {
        guard enabled else {
            center.removePendingNotificationRequests(withIdentifiers: [dailyReminderIdentifier])
            return true
        }

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            guard granted else {
                center.removePendingNotificationRequests(withIdentifiers: [dailyReminderIdentifier])
                return false
            }

            center.removePendingNotificationRequests(withIdentifiers: [dailyReminderIdentifier])

            let script = ProgressStore.shared.scriptMode
            let content = UNMutableNotificationContent()
            content.title = "文言衝3 · 今日連勝提醒".localizedScript(script)
            content.body = "只需 5 分鐘闖一關，穩穩守住你的 DSE 連勝紀錄！".localizedScript(script)
            content.sound = .default

            var dateComponents = DateComponents()
            dateComponents.hour = min(max(hour, 0), 23)
            dateComponents.minute = min(max(minute, 0), 59)

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            let request = UNNotificationRequest(
                identifier: dailyReminderIdentifier,
                content: content,
                trigger: trigger
            )

            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    func cancelDailyReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [dailyReminderIdentifier])
    }
}
