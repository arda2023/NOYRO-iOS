import SwiftUI

enum PublicPage: String, CaseIterable {
    case privacy = "NoyroPrivacyURL"
    case imprint = "NoyroImprintURL"
    case support = "NoyroSupportURL"
    case terms = "NoyroTermsURL"

    static func validate(_ value: String?) -> URL? {
        guard let value, let url = URL(string: value),
              url.scheme?.lowercased() == "https",
              let host = url.host, host.contains("."),
              url.user == nil, url.password == nil else { return nil }
        return url
    }

    var url: URL? { Self.validate(Bundle.main.object(forInfoDictionaryKey: rawValue) as? String) }
}

private enum ProviderInfo {
    static var address: String {
        let lines = ["Name", "Street", "City", "Country"].compactMap { part in
            Bundle.main.object(forInfoDictionaryKey: "NoyroProvider" + part) as? String
        }.filter { !$0.isEmpty }
        return lines.isEmpty ? "NOYRO" : lines.joined(separator: "\n")
    }
}

struct LegalLinks: View {
    var body: some View {
        NavigationLink("Datenschutz") { PrivacyDetails() }
        if let terms = PublicPage.terms.url { Link("Nutzungsbedingungen", destination: terms) }
        if let imprint = PublicPage.imprint.url { Link("Impressum", destination: imprint) }
        else {
            NavigationLink("Impressum") {
                List {
                    Section("NOYRO · Anbieter") {
                        Text(ProviderInfo.address).textSelection(.enabled)
                        ContactLink()
                    }
                }.navigationTitle("Impressum").navigationBarTitleDisplayMode(.inline)
            }
        }
        if let support = PublicPage.support.url { Link("Support", destination: support) }
        else { ContactLink() }
    }
}

private struct ContactLink: View {
    @Environment(\.openURL) private var openURL
    @State private var unavailable = false
    var body: some View {
        Button("Support per E-Mail", systemImage: "envelope") {
            if let url = URL(string: "mailto:kontakt@noyro.de?subject=NOYRO%20Support") {
                openURL(url) { accepted in if !accepted { unavailable = true } }
            }
        }
        .alert("kontakt@noyro.de", isPresented: $unavailable) {
            Button("Adresse kopieren") { UIPasteboard.general.string = "kontakt@noyro.de" }
            Button("Schließen", role: .cancel) {}
        }
    }
}

struct PrivacyDetails: View {
    var body: some View {
        List {
            if let url = PublicPage.privacy.url {
                Link("Datenschutzerklärung", destination: url)
            }
            Section("Verantwortlich") {
                Text(ProviderInfo.address + "\nkontakt@noyro.de").textSelection(.enabled)
            }
            Section("Auf deinem Gerät") {
                Text("Ohne Anmeldung speichert NOYRO Aufgaben, Schritte, Erinnerungen, Ritual und Timer lokal. Deine Gerätebackups können lokale Daten enthalten.")
                Text("Widgets können Aufgabentitel und Zeiten zeigen. Du kannst die Widgets vom Home-Bildschirm entfernen und Mitteilungen unter Einstellungen ausschalten.")
            }
            Section("Freiwilliges Konto") {
                Text("Bei der Anmeldung per E-Mail verarbeitet Supabase deine E-Mail-Adresse und dein Passwort. Bei Apple oder Google prüft Supabase stattdessen den Anmeldenachweis des gewählten Anbieters und dessen Konto-ID und E-Mail-Adresse. NOYRO speichert die Sitzung im iOS-Schlüsselbund.")
                Text("Mit Konto werden Aufgaben, Kategorien, Schritte, Termine, Erinnerungszeiten und Erledigungen unter deiner Nutzer-ID bei Supabase gespeichert und mit deinen Geräten abgeglichen. Der Dienst liefert auch deinen Premium-Status. Timer und Ritual bleiben lokal.")
            }
            Section("Löschen") {
                Text("Nach einem Abgleich bleibt für gelöschte Aufgaben eine Löschmarkierung ohne Titel und Schritte. Sie verhindert, dass ältere Geräte die Aufgabe wieder anlegen.")
                Text("Beim Abmelden bleibt die geschützte Kontodatei für die nächste Anmeldung auf dem Gerät. Unter Einstellungen → Konto → Konto löschen entfernst du dein Konto, seine Serverdaten und die Kontodatei dieses Geräts. Lokale Aufgaben außerhalb des Kontos bleiben erhalten.")
            }
            Section("Zwecke und Rechte") {
                Text("Wir verarbeiten Kontodaten und Inhalte, um die gewünschten Funktionen bereitzustellen (Art. 6 Abs. 1 lit. b DSGVO). Die Datenbank liegt in London. Technische Verbindungsdaten dienen dem sicheren Betrieb (Art. 6 Abs. 1 lit. f DSGVO).")
                Text("Für Auskunft, Berichtigung, Löschung, Einschränkung, Datenübertragung oder Widerspruch schreib an kontakt@noyro.de. Du kannst dich bei einer Datenschutzaufsicht beschweren.")
            }
            Section("Käufe und Analyse") {
                Text("App-Store-Käufe verarbeitet Apple. NOYRO prüft die Freischaltung über StoreKit oder dein Konto. Die App verwendet keine Werbe- oder Analyse-SDKs.")
            }
        }
        .navigationTitle("Datenschutz").navigationBarTitleDisplayMode(.inline)
    }
}
