import AppIntents
import Foundation

struct CaptureThought: AppIntent {
    static let title: LocalizedStringResource = "Gedanke festhalten"
    static let description = IntentDescription("Legt eine Aufgabe in die NOYRO-Inbox.")
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresAuthentication }

    @Parameter(title: "Aufgabe", requestValueDialog: "Was möchtest du festhalten?")
    var titleText: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let title = titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        let store = NoyroStore.shared
        guard !title.isEmpty, store.save(NoyroItem(title: title)) else {
            return .result(dialog: "Die Aufgabe konnte nicht gespeichert werden.")
        }
        return .result(dialog: "In der Inbox.")
    }
}

struct NoyroShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: CaptureThought(),
                    phrases: ["Gedanke festhalten mit \(.applicationName)", "Neue Aufgabe in \(.applicationName)"],
                    shortTitle: "Gedanke festhalten", systemImageName: "tray.and.arrow.down")
    }
}
