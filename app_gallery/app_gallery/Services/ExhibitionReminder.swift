import Foundation
import UserNotifications

/// Le système conserve les rappels hors de l’app. L’identifiant stable permet
/// d’annuler le bon rappel même après un redémarrage ou un changement de langue.
enum ExhibitionReminder {
    enum Moment: String, CaseIterable { case opening, ending }
    static func key(_ g: Gallery, _ moment: Moment, owner: UUID?) -> String {
        let prefix = owner.map { "cachet.profile.\($0.uuidString)" } ?? "cachet"
        return "\(prefix).\(g.id).\(moment.rawValue)"
    }
    static func fireDate(_ g: Gallery, _ moment: Moment) -> Date {
        (moment == .opening ? g.opening : g.ending).addingTimeInterval(moment == .opening ? -3600 : -86400)
    }
    static func pending() async -> Set<String> {
        Set(await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier))
    }
    static func toggle(_ g: Gallery, moment: Moment, owner: UUID?, language l: Language) async throws {
        let center = UNUserNotificationCenter.current()
        let id = key(g, moment, owner: owner)
        if await pending().contains(id) {
            center.removePendingNotificationRequests(withIdentifiers: [id])
            return
        }
        guard try await center.requestAuthorization(options: [.alert]),
              fireDate(g, moment) > Date() else { throw CocoaError(.userCancelled) }
        let content = UNMutableNotificationContent()
        content.title = g.name
        content.body = moment == .opening
            ? "\(l(g.event)) · \(l(g.exhibition)) · \(l.date(g.opening, "HH:mm"))"
            : l("Dernier jour demain pour « \(l(g.exhibition)) ».", "Tomorrow is the last day of \(l(g.exhibition)).")
        var components = Paris.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate(g, moment))
        components.timeZone = Paris.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try await center.add(.init(identifier: id, content: content, trigger: trigger))
    }
}
