import XCTest
import UserNotifications
import StoreKitTest
@testable import NOYRO

final class NoyroTests: XCTestCase {
    let today = Calendar.current.startOfDay(for: .now)

    func testTimerSurvivesPauseAndRestart() throws {
        var timer = FocusSession(itemID: nil, minutes: 5, now: today)
        timer.toggle(at: today.addingTimeInterval(10))
        let data = try JSONEncoder().encode(timer)
        timer = try JSONDecoder().decode(FocusSession.self, from: data)
        XCTAssertEqual(timer.remaining(at: today.shifted(1)), 290)
        timer.extend(at: today.shifted(1))
        timer.toggle(at: today.shifted(1))
        XCTAssertEqual(timer.remaining(at: today.shifted(1).addingTimeInterval(1)), 589)
        XCTAssertEqual(timer.remaining(at: today.shifted(2)), 0)
        timer.extend(at: today.shifted(2))
        XCTAssertEqual(timer.remaining(at: today.shifted(2)), 300)
    }

    func testDayBoundary() {
        let yesterday = today.shifted(-1)
        var value = Plan(items: [
            NoyroItem(title: "Offen", day: yesterday, reminderAt: yesterday),
            NoyroItem(title: "Fertig", day: yesterday, completedAt: yesterday),
            NoyroItem(title: "Später", day: today.shifted(1))
        ])
        value.reconcile()
        XCTAssertNil(value.items[0].day)
        XCTAssertNil(value.items[0].reminderAt)
        XCTAssertEqual(value.items[1].day, yesterday)
        XCTAssertEqual(value.items[2].day, today.shifted(1))
    }

    func testOfflineMergeDoesNotLoseFourthItem() {
        let rows = (1...4).map { NoyroItem(title: String($0), day: today, createdAt: today.addingTimeInterval(Double($0))) }
        var a = Plan(items: Array(rows.prefix(2)))
        var b = Plan(items: Array(rows.suffix(2)))
        a.merge(remote: rows)
        b.merge(remote: rows.reversed())
        XCTAssertEqual(a.on(today).map(\.title), ["1","2","3"])
        XCTAssertEqual(a.on(today), b.on(today))
        XCTAssertEqual(a.visible.count, 4)
        XCTAssertFalse(a.hasSpace(on: today))
        XCTAssertTrue(a.hasSpace(on: today, excluding: rows[0].id))
        XCTAssertNil(a.item(rows[3].id)?.day)
    }

    func testNewerDeletionWinsAndClearsTimer() {
        var item = NoyroItem(title: "Privat", day: today)
        var value = Plan(items: [item], session: FocusSession(itemID: item.id, minutes: 5))
        item.updatedAt = item.updatedAt.addingTimeInterval(10)
        item.deletedAt = item.updatedAt
        value.merge(remote: [item])
        XCTAssertNil(value.session)
        XCTAssertTrue(value.visible.isEmpty)
        XCTAssertEqual(value.items.count, 1)
        XCTAssertTrue(WidgetSnapshot(plan: value).rows.isEmpty)
        XCTAssertFalse(MarkdownFile(value).content.contains(item.title))
    }

    func testGuestAndAccountStorage() throws {
        let vault = LocalVault(directory: .temporaryDirectory.appending(path: UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: vault.directory) }
        let owner = UUID()
        let plan = Plan(items: [NoyroItem(title: "Test", day: today, steps: [StepItem(title: "Start")])])
        try vault.write(plan, for: owner)
        XCTAssertEqual(try vault.read(owner), plan)
        XCTAssertTrue(try vault.read(nil).items.isEmpty)
        XCTAssertTrue(try vault.read(UUID()).items.isEmpty)
        try vault.remove(owner)
        XCTAssertTrue(try vault.read(owner).items.isEmpty)
    }

    @MainActor
    func testStoreKitLifetime() async throws {
        let runtime = ProcessInfo.processInfo.operatingSystemVersion

        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "NOYRO", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        try XCTSkipIf(runtime.majorVersion == 26 && runtime.minorVersion == 5 && !session.disableDialogs,
                      "Apple FB22237318 – StoreKitTest-Konfiguration auf iOS 26.5 gestört. iOS 27 verwenden.")
        session.clearTransactions()
        defer { session.clearTransactions() }
        try await Task.sleep(for: .seconds(1))
        let store = PurchaseStore()
        try await store.load()
        XCTAssertNotNil(store.price)
        XCTAssertFalse(store.isPremium)
        try await store.buy()
        XCTAssertTrue(store.isPremium)
        let reopened = PurchaseStore()
        try await reopened.load()
        XCTAssertTrue(reopened.isPremium)
        try await reopened.restore()
        XCTAssertTrue(reopened.isPremium)
        let id = try XCTUnwrap(session.allTransactions().first?.identifier)
        try session.refundTransaction(identifier: id)
        // The refund arrives asynchronously through Transaction.updates.
        for _ in 0..<50 where reopened.isPremium {
            try await Task.sleep(for: .milliseconds(100))
        }
        try await reopened.load()
        XCTAssertFalse(reopened.isPremium)
    }
}

extension NoyroTests {
    func testWidgetChangesDayWithoutApp() throws {
        let future = today.shifted(1)
        let plan = Plan(items: [NoyroItem(title: "Heute", day: today), NoyroItem(title: "Morgen", day: future)])
        let data = try JSONEncoder().encode(WidgetSnapshot(plan: plan, date: today))
        let value = try JSONDecoder().decode(WidgetSnapshot.self, from: data)
        XCTAssertEqual(value.rows.map(\.title), ["Heute"])
        XCTAssertEqual(value.projected(to: future).rows.map(\.title), ["Morgen"])
        XCTAssertTrue(value.projected(to: today.shifted(2)).rows.isEmpty)
    }

    func testDeletionDropsTextAndSteps() {
        var item = NoyroItem(title: "Privat", steps: [StepItem(title: "Details")])
        var plan = Plan(items: [item])
        item.deletedAt = .now
        plan.save(item)
        XCTAssertEqual(plan.items.first?.id, item.id)
        XCTAssertEqual(plan.items.first?.title, "")
        XCTAssertTrue(plan.items[0].steps.isEmpty)
    }

    @MainActor
    func testReminderPriorityAndFiltering() {
        let next = today.shifted(1)
        let tasks = [
            NoyroItem(title: "Fertig", reminderAt: next, completedAt: today),
            NoyroItem(title: "Vorbei", reminderAt: today.addingTimeInterval(-5)),
            NoyroItem(title: "Gelöscht", reminderAt: next, deletedAt: today),
            NoyroItem(title: "Offen", reminderAt: next)
        ]
        let requests = ReminderService.requests(tasks: tasks, daily: today, timerEnd: next, now: today, foreign: [])
        XCTAssertEqual(requests.count, 3)
        XCTAssertTrue(requests.first?.identifier.hasSuffix(".timer") == true)
        XCTAssertTrue(requests.last?.identifier.hasSuffix(tasks[3].id.uuidString) == true)
        XCTAssertFalse(requests.contains { $0.content.body.contains("Offen") })
        let foreign = Set((0..<63).map(String.init))
        let limited = ReminderService.requests(tasks: tasks, daily: today, timerEnd: next, now: today, foreign: foreign)
        XCTAssertEqual(limited.count, 1)
        XCTAssertEqual(requests.first?.identifier, limited.first?.identifier)
    }
}

extension NoyroTests {
    @MainActor
    func testIsolatedKeychainRotation() throws {
        let service = "noyro.test." + UUID().uuidString
        let vault = CloudKeychain(service: service)
        defer {
            vault.clear()
            UserDefaults.standard.removeObject(forKey: service + ".signedOut")
        }
        let id = UUID()
        for version in 1...2 {
            let session = CloudSession(id: id, accessToken: "test-\(version)", refreshToken: "test", expiresAt: .now)
            try vault.save(session)
            let restored = try XCTUnwrap(CloudKeychain(service: service).load())
            XCTAssertEqual(restored.id, id)
            XCTAssertEqual(restored.accessToken, session.accessToken)
        }
        vault.clear()
        XCTAssertNil(try vault.load())
    }
}

extension NoyroTests {
    @MainActor
    func testAlarmBeforeMidnightAndMoving() throws {
        let day = today.shifted(1)
        var item = NoyroItem(title: "Termin", day: day, category: .work)
        item.setTime(day.addingTimeInterval(600), lead: 30)
        XCTAssertEqual(item.reminderAt, day.addingTimeInterval(-1200))
        let requests = ReminderService.requests(tasks: [item], daily: nil, timerEnd: nil, now: today, foreign: [])
        let trigger = try XCTUnwrap(requests.first?.trigger as? UNCalendarNotificationTrigger)
        XCTAssertEqual(trigger.dateComponents.date, item.reminderAt)
        XCTAssertTrue(requests.first?.content.body.contains("30") == true)
        item.move(to: day.shifted(1))
        XCTAssertEqual(item.reminderAt, day.shifted(1).addingTimeInterval(-1200))
        XCTAssertEqual(item.leadMinutes, 30)
        let copy = try JSONDecoder().decode(NoyroItem.self, from: JSONEncoder().encode(item))
        XCTAssertEqual(copy, item)
        item.move(to: nil)
        XCTAssertNil(item.eventTime)
        XCTAssertNil(item.reminderAt)
        XCTAssertEqual(item.category, .work)
    }

    func testAppointmentOrderAndLegacy() throws {
        let time = today.addingTimeInterval(36000)
        let a = NoyroItem(title: "Erster", day: today, scheduledAt: time)
        let b = NoyroItem(title: "Zweiter", day: today, reminderAt: time.addingTimeInterval(-1800), scheduledAt: time.addingTimeInterval(1800))
        let plan = Plan(items: [b, a])
        XCTAssertEqual(plan.on(today).map(\.id), [a.id, b.id])
        XCTAssertEqual(WidgetSnapshot(plan: plan, date: today).rows.first?.time, time)
        let old = NoyroItem(title: "Alt", day: today, reminderAt: time)
        let decoded = try JSONDecoder().decode(NoyroItem.self, from: JSONEncoder().encode(old))
        XCTAssertEqual(decoded.leadMinutes, 0)
        XCTAssertEqual(decoded.eventTime, time)
    }

    @MainActor
    func testMonthlyAndYearlyAccess() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "NOYRO", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        try XCTSkipUnless(session.disableDialogs, "StoreKitTest benötigt einen Simulator mit deaktivierbaren Dialogen.")
        session.clearTransactions()
        defer { session.clearTransactions() }
        try await Task.sleep(for: .seconds(1))
        let store = PurchaseStore()
        try await store.load()
        XCTAssertEqual(store.available.count, 3)
        for offer in [PurchaseStore.Offer.monthly, .yearly] {
            try await store.buy(offer)
            XCTAssertTrue(store.isPremium)
            let restored = PurchaseStore()
            try await restored.restore()
            XCTAssertTrue(restored.isPremium)
            try session.expireSubscription(productIdentifier: offer.id)
            try await Task.sleep(for: .milliseconds(500))
            try await store.restore()
            for _ in 0..<20 where store.isPremium {
                try await Task.sleep(for: .milliseconds(100))
                await store.recheck()
            }
            XCTAssertFalse(store.isPremium)
        }
    }
}

extension NoyroTests {
    func testCategoryIdentityAcrossEditsAndDeletion() throws {
        var plan = Plan()
        var label = CustomCategory(name: "  Kurze   Reisen ", rgb: 0x245B9A)
        XCTAssertTrue(plan.updateCategory(label))
        XCTAssertEqual(plan.categories.first?.name, "Kurze Reisen")
        XCTAssertFalse(plan.updateCategory(CustomCategory(name: "kurze Reisen", rgb: 5)))
        XCTAssertFalse(plan.updateCategory(CustomCategory(name: "ARBEIT", rgb: 5)))
        XCTAssertFalse(plan.updateCategory(CustomCategory(name: " ", rgb: 0)))
        XCTAssertFalse(plan.updateCategory(CustomCategory(name: "Farbe", rgb: -1)))
        XCTAssertEqual(plan.syncRows.count, 1)
        XCTAssertTrue(plan.visible.isEmpty)
        let item = NoyroItem(title: "Zug", customCategoryID: label.id)
        plan.save(item)
        label.name = "Urlaub"
        label.rgb = 0xAE4544
        XCTAssertTrue(plan.updateCategory(label))
        let copy = try JSONDecoder().decode(Plan.self, from: JSONEncoder().encode(plan))
        XCTAssertEqual(copy, plan)
        XCTAssertEqual(copy.categories.first?.rgb, label.rgb)
        XCTAssertTrue(MarkdownFile(copy).content.contains("Urlaub"))
        XCTAssertTrue(plan.updateCategory(label, remove: true))
        plan.merge(remote: copy.syncRows)
        XCTAssertTrue(plan.categories.isEmpty)
        XCTAssertNil(plan.item(item.id)?.categoryID)
        XCTAssertEqual(plan.visible.first?.title, "Zug")
        XCTAssertFalse(MarkdownFile(plan).content.contains("Urlaub"))
    }

    func testPresetCompatibilityAndCategorySync() throws {
        var plan = Plan(items: [NoyroItem(title: "Alt", category: .work)])
        let legacy = try JSONEncoder().encode(plan)
        XCTAssertFalse(String(decoding: legacy, as: UTF8.self).contains("definitions"))
        XCTAssertEqual(try JSONDecoder().decode(Plan.self, from: legacy).visible.first?.categoryID, .preset(.work))
        let label = CustomCategory(name: "Freizeit", rgb: 0x0C2213)
        XCTAssertTrue(plan.updateCategory(label))
        let rows = try plan.syncRows.map { try CloudRecord($0, encoder: JSONEncoder()).item(decoder: JSONDecoder()) }
        var remote = Plan()
        remote.merge(remote: rows)
        XCTAssertEqual(remote.categories, plan.categories)
        XCTAssertEqual(remote.visible, plan.visible)
        XCTAssertTrue(remote.isValid)
    }
}
