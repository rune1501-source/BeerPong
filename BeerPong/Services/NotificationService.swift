import UserNotifications

struct NotificationService {

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func scheduleMatchNotification(teamName: String, tableNumber: Int, delaySeconds: TimeInterval = 1) {
        let content = UNMutableNotificationContent()
        content.title = "Ihr seid dran! 🍺"
        content.body = "\(teamName) - bitte zu Tisch \(tableNumber)!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(delaySeconds, 1), repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    static func scheduleTournamentEndNotification(winnerTeamName: String) {
        let content = UNMutableNotificationContent()
        content.title = "Turnier beendet! 🏆"
        content.body = "Gewinner: \(winnerTeamName)"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }
}
