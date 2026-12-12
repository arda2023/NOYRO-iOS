import SwiftUI
import StoreKit
import UserNotifications

struct SettingsView: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("scheme") private var scheme = 0
    @AppStorage("haptics") private var haptics = true
    @State private var subscriptions = false
    var body: some View {
        @Bindable var model = store
        NavigationStack {
            Form {
                Section {
                    NavigationLink { AccountView() } label: {
                        Label {
                            VStack(alignment: .leading) {
                                Text(store.cloud.email ?? (store.owner == nil ? "Anmelden" : "Konto"))
                                Text(store.owner == nil ? "Nur auf diesem Gerät" : store.syncFailure ?? "Synchronisierung aktiv")
                                    .font(.footnote).foregroundStyle(Color.muted)
                            }
                        } icon: { Image(systemName: "person.crop.circle").font(.title2) }
                    }
                    NavigationLink { PremiumView() } label: {
                        Label(store.premium ? "Premium aktiv" : "NOYRO Premium", systemImage: "sparkles")
                    }
                    if store.premium {
                        NavigationLink { ReviewView() } label: { Label("Rückblick & Export", systemImage: "chart.bar") }
                    }
                }
                Section("Alltag") {
                    Picker("Erscheinungsbild", systemImage: "circle.lefthalf.filled", selection: $scheme) {
                        Text("System").tag(0)
                        Text("Hell").tag(1)
                        Text("Dunkel").tag(2)
                    }
                    NavigationLink { ReminderSettings() } label: { Label("Mitteilungen", systemImage: "bell") }
                    Toggle("Haptik", systemImage: "hand.tap", isOn: $haptics).tint(.done)
                    Toggle("Tägliches Ritual", systemImage: "leaf", isOn: $model.ritual.enabled).tint(.done)
                    if store.ritual.enabled {
                        TextField("Dein Ritual", text: $model.ritual.title)
                            .onSubmit { if store.ritual.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { store.ritual.title = "Wasser trinken" } }
                    }
                }
                Section("App Store") {
                    Button("Abos verwalten", systemImage: "creditcard") { subscriptions = true }
                    RestoreButton()
                }
                Section("Rechtliches") {
                    LegalLinks()
                }
                Section {
                    HStack {
                        Spacer()
                        Image("Brand").renderingMode(.template).resizable().scaledToFit().frame(height: 32)
                        Text("1.0").font(.footnote)
                        Spacer()
                    }.foregroundStyle(Color.muted).listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Einstellungen").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Schließen", systemImage: "xmark") { dismiss() } }
            .manageSubscriptionsSheet(isPresented: $subscriptions)
        }
    }
}

struct ReminderSettings: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @AppStorage("taskAlerts") private var tasks = false
    @AppStorage("timerAlerts") private var timer = false
    @AppStorage("dailyAlerts") private var daily = false
    @AppStorage("dailyMinutes") private var minutes = 540
    @State private var denied = false
    @State private var asking = false
    var body: some View {
        Form {
            Section {
                Toggle("Tagesplanung", isOn: guarded($daily))
                if daily {
                    DatePicker("Uhrzeit", selection: Binding(get: { NoyroStore.time(minutes) }, set: { date in
                        minutes = Calendar.current.component(.hour, from: date) * 60 + Calendar.current.component(.minute, from: date)
                        store.reschedule()
                    }), displayedComponents: .hourAndMinute)
                }
                Toggle("Aufgabenerinnerungen", isOn: guarded($tasks))
                Toggle("Timerende", isOn: guarded($timer))
            }.disabled(asking).tint(.done)
            if denied {
                Section {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        Button("iOS-Einstellungen öffnen") { openURL(url) }
                    }
                } header: { Text("Mitteilungen sind ausgeschaltet") }
            }
        }.navigationTitle("Mitteilungen")
        .task(id: phase) {
            guard phase == .active else { return }
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            denied = status == .denied
        }
    }
    private func guarded(_ value: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue }, set: { enabled in
            Task {
                asking = true
                defer { asking = false }
                if enabled {
                    denied = !(await store.authorize())
                    value.wrappedValue = !denied
                } else { value.wrappedValue = false }
                store.reschedule()
            }
        })
    }
}

struct AccountView: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.openURL) private var openURL
    @State private var email = ""
    @State private var password = ""
    @State private var register = false
    @State private var confirming = false
    @State private var code = ""
    @State private var signupVerifier: String?
    @State private var showAppleRemoval = false
    @State private var transfer = false
    @State private var deleting = false
    @State private var notice: String?
    @State private var working = false

    var body: some View {
        Form {
            if let id = store.owner {
                Section {
                    Label(store.cloud.email ?? "Lokales Konto", systemImage: "person.crop.circle")
                    if store.cloud.userID == id {
                        LabeledContent("Zugang", value: store.cloud.isPremium ? "Premium" : "Basis")
                    }
                    if let time = store.lastSync { LabeledContent("Letzter Abgleich", value: time.dateText("dd.MM. HH:mm")) }
                    Button("Jetzt abgleichen", systemImage: "arrow.triangle.2.circlepath") {
                        Task { await store.refresh() }
                    }
                    if let reason = store.syncFailure { Text(reason).font(.footnote).foregroundStyle(Color.muted) }
                }
                Section {
                    Button("Abmelden") { leave(false) }
                    if store.cloud.userID == id {
                        Button("Konto löschen", role: .destructive) { deleting = true }
                    }
                } footer: {
                    if store.cloud.userID == nil { Text("Zum Wechseln oder erneuten Anmelden zuerst abmelden.") }
                }
            } else {
                Section {
                    IdentityButtons(working: $working, notice: $notice, submit: login)
                }.listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                Section {
                    TextField("E-Mail", text: $email).keyboardType(.emailAddress).textContentType(.emailAddress)
                        .autocorrectionDisabled().textInputAutocapitalization(.never)
                    if confirming {
                        TextField("Bestätigungscode", text: $code)
                            .textContentType(.oneTimeCode).keyboardType(.numberPad)
                    } else {
                        SecureField(register ? "Passwort · mind. 8 Zeichen" : "Passwort", text: $password)
                            .textContentType(register ? .newPassword : .password)
                            .onSubmit(submit)
                    }
                    if !store.plan.visible.isEmpty || !store.plan.categories.isEmpty {
                        Toggle(store.plan.categories.isEmpty ? "Lokale Aufgaben ins Konto verschieben" :
                               "Lokale Aufgaben und Kategorien übernehmen", isOn: $transfer).tint(.done)
                    }
                } header: {
                    Text(confirming ? "E-Mail bestätigen" : register ? "Konto erstellen" : "Mit E-Mail anmelden").font(.title3.bold()).textCase(nil)
                }
                Section {
                    NavigationLink("Datenschutz") { PrivacyDetails() }
                } footer: {
                    Text("Mit Konto synchronisiert NOYRO deine Aufgaben über Supabase. Ohne Anmeldung bleiben sie lokal.")
                }
                Section {
                    Button(confirming ? "Code bestätigen" : register ? "Registrieren" : "Anmelden", action: submit)
                        .buttonStyle(MainButton()).disabled(!valid)
                    Button(register || confirming ? "Zum Login" : "Konto erstellen") {
                        register = !register && !confirming
                        confirming = false
                        notice = nil
                        code = ""
                    }
                        .frame(maxWidth: .infinity)
                }.listRowBackground(Color.clear).listRowSeparator(.hidden)
            }
            if working || store.syncing { ProgressView() }
            if let notice { Text(notice).font(.subheadline) }
        }.disabled(working || store.syncing)
        .onDisappear { password = ""; code = "" }
        .onOpenURL { url in
            guard store.owner == nil, !working, !store.syncing,
                  let verifier = signupVerifier, let authCode = IdentityProof.emailCode(url) else { return }
            login(.signupCallback(code: authCode, verifier: verifier))
        }
        .navigationTitle("NOYRO-Konto").navigationBarTitleDisplayMode(.inline)
        .alert("NOYRO-Konto gelöscht", isPresented: $showAppleRemoval) {
            Button("OK", role: .cancel) {}
            if let link = URL(string: "https://support.apple.com/de-de/102571") {
                Button("Apple-Anleitung") { openURL(link) }
            }
        } message: {
            Text("Entferne auch die Apple-Verknüpfung auf dem iPhone unter Einstellungen → dein Name → Mit Apple anmelden → NOYRO → Löschen.")
        }
        .confirmationDialog("Konto und synchronisierte Aufgaben endgültig löschen?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Konto löschen", role: .destructive) { leave(true) }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Der Zugang über dieses Konto geht verloren. Apple-Abos laufen weiter. Kündige sie bei Bedarf in „Abos verwalten“. Einmalkäufe bleiben erhalten.") }
    }

    private var address: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var valid: Bool {
        address.contains("@") && (confirming ? (6...10).contains(code.count) : !password.isEmpty && (!register || password.count >= 8))
    }
    private func submit() {
        guard valid else { return }
        let verifier = register && !confirming ? IdentityProof.random() : nil
        signupVerifier = verifier
        login(confirming ? .confirmation(email: address, code: code) :
            .password(email: address, password: password, register: register,
                      challenge: verifier.map(IdentityProof.challenge)))
    }
    private func login(_ identity: CloudIdentity) {
        guard !working else { return }
        working = true
        notice = nil
        Task {
            defer { working = false }
            do {
                let success = try await store.connect(identity, transfer: transfer)
                password = ""
                code = ""
                register = false
                confirming = !success && (Bundle.main.object(forInfoDictionaryKey: "NoyroEmailCode") as? Bool == true)
                if !success {
                    notice = confirming ? "Gib den Code aus deiner E-Mail ein." : "Bitte bestätige deine E-Mail und melde dich dann an."
                }
                if success { transfer = false; signupVerifier = nil }
            } catch {
                if case .identity = identity { notice = "Anmeldung nicht möglich. Bitte versuche es erneut." }
                else if case .signupCallback = identity { notice = "Bitte melde dich mit deiner E-Mail und deinem Passwort an." }
                else { notice = NoyroStore.describe(error) }
            }
        }
    }
    private func leave(_ delete: Bool) {
        working = true
        notice = nil
        Task {
            defer { working = false }
            do {
                let removeApple = delete && (try? CloudKeychain().load())?.appleUser != nil
                try await store.disconnect(delete: delete)
                showAppleRemoval = removeApple
                email = ""
                password = ""
                transfer = false
            } catch { notice = NoyroStore.describe(error) }
        }
    }
}
