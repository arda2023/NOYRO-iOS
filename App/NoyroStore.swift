import SwiftUI
import WidgetKit
import UserNotifications
import AuthenticationServices

enum Page: Hashable { case today, focus, inbox }
enum Sheet: Identifiable {
    case editor(NoyroItem), settings, choose(Date)
    var id: String {
        switch self {
        case .editor(let item): item.id.uuidString
        case .settings: "settings"
        case .choose: "choose"
        }
    }
}

@MainActor @Observable
final class NoyroStore {
    static let shared = NoyroStore()
    let purchases = PurchaseStore()
    let cloud = CloudService()
    let reminders = ReminderService()
    private let vault = LocalVault()
    private let prefs = UserDefaults.standard
    private(set) var owner: UUID?
    private(set) var plan = Plan()
    private(set) var loadFailed = false
    private(set) var syncing = false
    private(set) var lastSync: Date?
    var syncFailure: String?
    var message: String?
    var tab = Page.today
    var sheet: Sheet?
    var day = Calendar.current.startOfDay(for: .now)
    var today = Calendar.current.startOfDay(for: .now)
    var feedback = 0
    var solo = false
    var selection: UUID?
    var duration = 25
    var toast: String?
    var pendingStart: FocusSession?
    @ObservationIgnored private var debounce: Task<Void, Never>?
    @ObservationIgnored private var needsSync = false
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    var premium: Bool { purchases.isPremium || (owner != nil && cloud.userID == owner && cloud.isPremium) }

    var ritual: Ritual {
        get { plan.ritual ?? Ritual() }
        set {
            guard !loadFailed else { return }
            var copy = plan
            copy.ritual = newValue
            do {
                try vault.write(copy, for: owner)
                plan = copy
            } catch { message = "Das Ritual konnte nicht gespeichert werden." }
        }
    }

    init() {
        restoreLocalPlan()
        if !loadFailed, plan.ritual == nil,
           prefs.object(forKey: "ritualEnabled") != nil || prefs.object(forKey: "ritual") != nil {
            ritual = Ritual(enabled: prefs.bool(forKey: "ritualEnabled"),
                            title: prefs.string(forKey: "ritual") ?? "Wasser trinken",
                            completedDay: prefs.string(forKey: "ritualDate") ?? "")
            if plan.ritual != nil {
                for key in ["ritual", "ritualEnabled", "ritualDate"] { prefs.removeObject(forKey: key) }
            }
        }
        if plan.session != nil { tab = .focus }
    }

    // An owner ID in preferences alone never authorizes reading a private plan.
    // A cached Keychain session still allows offline work.
    static func cachedOwner(_ saved: UUID?, in keychain: any CloudSessionStore) throws -> UUID? {
        guard let saved, try keychain.load()?.id == saved else { return nil }
        return saved
    }

    func restoreLocalPlan() {
        let saved = prefs.string(forKey: "owner").flatMap(UUID.init(uuidString:))
        do {
            if let verified = try Self.cachedOwner(saved, in: CloudKeychain()) {
                owner = verified
            } else {
                owner = nil
                prefs.removeObject(forKey: "owner")
                if saved != nil { Task { await reminders.clear() } }
            }
            readPlan()
        } catch {
            loadFailed = true
        }
    }

    private func readPlan() {
        do {
            plan = try vault.read(owner)
            loadFailed = false
            rollDay()
        } catch {
            loadFailed = true
            message = "Deine Aufgaben konnten nicht geladen werden. Die gespeicherten Daten bleiben erhalten."
        }
    }

    func rollDay() {
        guard !loadFailed else { return }
        let start = Calendar.current.startOfDay(for: .now)
        if today != start { today = start; day = start }
        var copy = plan
        copy.reconcile()
        if copy != plan { commit(copy) }
        else { publish() }
    }

    func show(_ text: String) {
        toastTask?.cancel()
        toast = text
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { toast = nil }
        }
    }

    @discardableResult
    func save(_ item: NoyroItem) -> Bool {
        guard !item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard item.isValid else { message = "Dauer oder Schritte sind ungültig."; return false }
        if let date = item.day, !item.done, item.deletedAt == nil,
           !plan.hasSpace(on: date, excluding: item.id) {
            message = "Für diesen Tag sind schon drei Dinge geplant."
            return false
        }
        var copy = plan
        copy.save(item)
        return commit(copy)
    }

    func updateCategory(_ category: CustomCategory, remove: Bool = false) -> Bool {
        var copy = plan
        return copy.updateCategory(category, remove: remove) && commit(copy)
    }

    func toggle(_ item: NoyroItem) {
        guard var value = plan.item(item.id) else { return }
        value.completedAt = value.done ? nil : .now
        if let date = value.day, !value.done, date < today { value.move(to: nil) }
        if save(value) { feedback += 1 }
    }

    func move(_ item: NoyroItem, to date: Date?) {
        var value = item
        value.move(to: date)
        if let alarm = value.reminderAt, alarm <= .now, alarm != item.reminderAt {
            sheet = .editor(value)
            return
        }
        if save(value) {
            feedback += 1
            if let date { show(date == today ? "Für heute geplant" : "Eingeplant") }
            else { show("In der Inbox") }
        }
    }

    func start(_ item: NoyroItem?, minutes: Int) {
        let session = FocusSession(itemID: item?.id, minutes: minutes)
        if let active = plan.session, active.remaining(at: .now) > 0 {
            if active.itemID == item?.id { tab = .focus }
            else { pendingStart = session }
            return
        }
        launch(session)
    }

    func launch(_ session: FocusSession) {
        var copy = plan
        copy.session = FocusSession(itemID: session.itemID, minutes: Int(session.duration / 60))
        if commit(copy) { tab = .focus; feedback += 1 }
    }

    func changeSession(_ change: (inout FocusSession) -> Void) {
        guard var session = plan.session else { return }
        change(&session)
        var copy = plan
        copy.session = session
        if commit(copy) { feedback += 1 }
    }

    func finish(complete: Bool) {
        var copy = plan
        if complete, var item = copy.item(copy.session?.itemID) {
            item.completedAt = .now
            copy.save(item)
        }
        copy.session = nil
        if commit(copy) {
            feedback += 1
            selection = nil
            if complete { tab = .today }
        }
    }

    @discardableResult
    private func commit(_ value: Plan, upload: Bool = true) -> Bool {
        guard !loadFailed else { return false }
        do {
            try vault.write(value, for: owner)
            let changed = value.items != plan.items || value.definitions != plan.definitions
            plan = value
            publish()
            if changed && upload { queueSync() }
            return true
        } catch {
            message = "Speichern fehlgeschlagen. Prüfe den freien Speicherplatz."
            return false
        }
    }

    private func publish() {
        WidgetSnapshot(plan: plan).write()
        WidgetCenter.shared.reloadAllTimelines()
        reschedule()
    }

    func reschedule() {
        let items = prefs.bool(forKey: "taskAlerts") ? plan.visible : []
        let timer = prefs.bool(forKey: "timerAlerts") ? plan.session?.end : nil
        let daily = prefs.bool(forKey: "dailyAlerts") ? Self.time(prefs.object(forKey: "dailyMinutes") as? Int ?? 540) : nil
        Task { await reminders.schedule(tasks: items, daily: daily, timerEnd: timer) }
    }

    static func time(_ minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    func authorize() async -> Bool {
        (try? await reminders.authorize()) == true
    }

    private func switchTo(_ id: UUID?) {
        guard owner != id else { return }
        debounce?.cancel()
        needsSync = false
        if case .editor = sheet { sheet = nil }
        if case .choose = sheet { sheet = nil }
        pendingStart = nil
        syncFailure = nil
        owner = id
        prefs.set(id?.uuidString, forKey: "owner")
        plan = Plan()
        lastSync = nil
        selection = nil
        solo = false
        day = today
        tab = .today
        toastTask?.cancel()
        toast = nil
        Task { await reminders.clear() }
        WidgetSnapshot().write()
        WidgetCenter.shared.reloadAllTimelines()
        readPlan()
    }

    func connect(_ identity: CloudIdentity, transfer: Bool) async throws -> Bool {
        guard !syncing else { throw CloudError.busy }
        syncing = true
        defer { syncing = false }
        try await cloud.authenticate(identity)
        guard let id = cloud.userID else { return false }
        let guest = plan
        let local = owner == nil && transfer ? guest.syncRows.filter { $0.deletedAt == nil || $0.categoryDefinition?.removed == false } : []
        switchTo(id)
        if !local.isEmpty {
            var copy = plan
            copy.merge(remote: local)
            let movingTimer = copy.session == nil && guest.session?.itemID != nil
            if movingTimer { copy.session = guest.session }
            guard commit(copy, upload: false) else { throw CocoaError(.fileWriteUnknown) }
            // Moving tasks must not erase the local ritual or an independent timer.
            let keepTimer = guest.session?.itemID == nil ? guest.session : nil
            if guest.ritual != nil || keepTimer != nil {
                try vault.write(Plan(ritual: guest.ritual, session: keepTimer), for: nil)
            } else {
                try vault.remove(nil)
            }
        }
        queueSync()
        return true
    }

    func disconnect(delete: Bool) async throws {
        guard !syncing else { throw CloudError.busy }
        syncing = true
        defer { syncing = false }
        let old = owner
        if delete {
            do { try await cloud.deleteAccount() }
            catch CloudError.signedOut {
                switchTo(nil)
                throw CloudError.signedOut
            }
        }
        switchTo(nil)
        if delete, let old { try vault.remove(old) }
        if !delete { await cloud.signOut() }
    }

    static func invalidAppleCredential(_ state: ASAuthorizationAppleIDProvider.CredentialState) -> Bool {
        state == .revoked || state == .notFound
    }

    // A provider outage must not turn a temporary offline session into a logout.
    func checkAppleCredential() async {
        guard let owner, let saved = try? CloudKeychain().load(), saved.id == owner,
              let user = saved.appleUser,
              let state = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: user),
              Self.invalidAppleCredential(state), self.owner == owner,
              let active = try? CloudKeychain().load(), active.id == owner,
              active.appleUser == user, active.refreshToken == saved.refreshToken else { return }
        sheet = nil
        switchTo(nil)
        message = "Deine Apple-Anmeldung ist nicht mehr gültig. Melde dich erneut an."
        await cloud.signOut()
    }

    private func queueSync() {
        guard owner != nil else { return }
        debounce?.cancel()
        debounce = Task {
            do { try await Task.sleep(for: .milliseconds(650)) } catch { return }
            // The request runs independently of the debounce timer.
            Task { await self.refresh() }
        }
    }

    func refresh() async {
        guard owner != nil, !loadFailed else { return }
        if syncing { needsSync = true; return }
        syncing = true
        defer {
            syncing = false
            if needsSync { needsSync = false; queueSync() }
        }
        do {
            if cloud.userID == nil { try await cloud.restore() }
            guard let id = cloud.userID, owner == id else {
                throw CloudError.signedOut
            }
            let remote = try await cloud.sync(plan.syncRows)
            guard owner == id else { return }
            var copy = plan
            copy.merge(remote: remote)
            if copy != plan {
                guard commit(copy, upload: false) else { return }
                if copy.syncRows.sorted(by: { $0.id.uuidString < $1.id.uuidString }) != remote.sorted(by: { $0.id.uuidString < $1.id.uuidString }) { needsSync = true }
            }
            syncFailure = nil
            lastSync = .now
        } catch CloudError.signedOut {
            sheet = nil
            switchTo(nil)
            message = "Deine Sitzung ist abgelaufen. Melde dich erneut an, um deine Kontoaufgaben zu sehen."
        } catch is CancellationError {
            return
        } catch {
            syncFailure = Self.describe(error)
        }
    }

    static func describe(_ error: Error) -> String {
        switch error {
        case CloudError.signedOut: "Bitte erneut anmelden."
        case CloudError.busy: "Der Abgleich läuft noch."
        case CloudError.server(_, "email_not_confirmed"): "Bitte bestätige zuerst deine E-Mail."
        case CloudError.server(_, "otp_expired"): "Der Code ist ungültig oder abgelaufen."
        case CloudError.server(_, "provider_disabled"): "Diese Anmeldung ist derzeit nicht verfügbar."
        case CloudError.server(_, "email_address_not_authorized"): "Der E-Mail-Versand ist noch nicht freigeschaltet."
        case CloudError.server(429, _): "Zu viele Versuche. Bitte warte kurz."
        case CloudError.server(400, _), CloudError.server(422, _): "Prüfe E-Mail und Passwort."
        case is URLError: "Keine Verbindung. Deine Aufgaben bleiben lokal gespeichert."
        default: "Die Anfrage ist fehlgeschlagen. Bitte versuche es erneut."
        }
    }

    func route(_ route: AppRoute) {
        // A link must not discard an edit or interrupt an account operation.
        guard sheet == nil, !loadFailed else { return }
        switch route {
        case .capture: sheet = .editor(NoyroItem(title: ""))
        case .focus(let id):
            tab = .focus
            if let item = plan.item(id), !item.done {
                selection = item.id
                duration = item.minutes
            }
        case .item(let id):
            if let item = plan.item(id) { sheet = .editor(item) }
        case .today: day = today; tab = .today
        }
    }
}
