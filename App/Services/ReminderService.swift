import Foundation
import OSLog
import UserNotifications

@MainActor
final class ReminderService {
    private static let prefix = "de.noyro.focus.reminders.v1."
    private static let limit = 64
    private static let log = Logger(subsystem: "de.noyro.focus", category: "Reminders")
    private let center = UNUserNotificationCenter.current()

    // MainActor alone allows calls to interleave at each notification-center await.
    private static var tail: Task<Void, Never>?

    init() {}

    func authorize() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func schedule(tasks: [NoyroItem], daily: Date?, timerEnd: Date?) async {
        await serialize {
            let status = await self.center.notificationSettings().authorizationStatus
            switch status {
            case .authorized, .provisional, .ephemeral:
                await self.reconcile(tasks: tasks, daily: daily, timerEnd: timerEnd)
            default:
                await self.removeOwned()
            }
        }
    }

    func clear() async {
        await serialize { await self.removeOwned() }
    }

    private func serialize(_ operation: @escaping @MainActor () async -> Void) async {
        let previous = Self.tail
        let next = Task {
            await previous?.value
            await operation()
        }
        Self.tail = next
        await next.value
    }

    private static func owns(_ request: UNNotificationRequest) -> Bool {
        guard !(request.trigger is UNPushNotificationTrigger) else { return false }
        let id = request.identifier
        if id == prefix + "daily" || id == prefix + "timer" { return true }
        let taskPrefix = prefix + "task."
        return id.hasPrefix(taskPrefix) && UUID(uuidString: String(id.dropFirst(taskPrefix.count))) != nil
    }

    private func removeOwned() async {
        let pending = await center.pendingNotificationRequests().filter(Self.owns)
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier))
        let delivered = await center.deliveredNotifications().map(\.request).filter(Self.owns)
        center.removeDeliveredNotifications(withIdentifiers: delivered.map(\.identifier))
    }

    private func reconcile(tasks: [NoyroItem], daily: Date?, timerEnd: Date?) async {
        let pending = await center.pendingNotificationRequests()
        let owned = pending.filter(Self.owns)
        let foreign = Set(pending.filter { !Self.owns($0) }.map(\.identifier))
        let plan = Self.requests(tasks: tasks, daily: daily, timerEnd: timerEnd,
                                 now: Date(), foreign: foreign)
        let wanted = Set(plan.map(\.identifier))
        let obsolete = owned.map(\.identifier).filter { !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: obsolete)

        for request in plan {
            if let existing = owned.first(where: { $0.identifier == request.identifier }),
               existing.content == request.content, existing.trigger == request.trigger {
                continue
            }
            if request.trigger?.repeats == false,
               (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() == nil {
                center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                continue
            }
            do {
                // A matching identifier replaces the previous time and content.
                try await center.add(request)
            } catch {
                center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                Self.log.error("Erinnerung konnte nicht geplant werden: \(error.localizedDescription, privacy: .private)")
            }
        }
    }

    static func requests(tasks: [NoyroItem], daily: Date?, timerEnd: Date?,
                                 now: Date, foreign: Set<String>) -> [UNNotificationRequest] {
        let capacity = max(0, limit - foreign.count)
        var requests: [UNNotificationRequest] = []
        var used = foreign
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt

        func append(_ key: String, title: String, body: String, at date: Date, daily: Bool = false) {
            let id = prefix + key
            guard requests.count < capacity, daily || date > now,
                  used.insert(id).inserted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default

            // Floating local wall time for daily planning, absolute instants otherwise.
            let parts: DateComponents
            if daily {
                parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            } else {
                let rounded = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.up))
                parts = utc.dateComponents([.calendar, .timeZone, .year, .month, .day,
                                            .hour, .minute, .second], from: rounded)
            }
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: daily)
            requests.append(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }

        if let timerEnd {
            append("timer", title: "NOYRO", body: "Dein Timer ist abgelaufen.", at: timerEnd)
        }
        if let daily {
            append("daily", title: "Tagesplanung", body: "Plane deinen Tag mit NOYRO.",
                   at: daily, daily: true)
        }
        let upcoming = tasks.compactMap { item -> (date: Date, item: NoyroItem)? in
            guard item.completedAt == nil, item.deletedAt == nil,
                  let date = item.reminderAt, date > now else { return nil }
            return (date, item)
        }.sorted {
            if $0.date == $1.date { return $0.item.id.uuidString < $1.item.id.uuidString }
            return $0.date < $1.date
        }
        for (date, item) in upcoming {
            guard requests.count < capacity else { break }
            let body = item.leadMinutes.flatMap { lead -> String? in
                guard lead > 0 else { return nil }
                if lead == 1440 { return "Dein Termin ist in 24 Stunden." }
                if lead.isMultiple(of: 60) { return "Dein Termin ist in " + (lead == 60 ? "einer Stunde." : "\(lead/60) Stunden.") }
                return "Dein Termin ist in \(lead) Minuten."
            } ?? "Zeit für deine Aufgabe."
            append("task." + item.id.uuidString, title: "Aufgabe", body: body, at: date)
        }
        return requests
    }
}
