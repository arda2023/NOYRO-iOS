import SwiftUI
import UserNotifications
import AuthenticationServices

@main
struct NOYROApp: App {
    @State private var store = NoyroStore.shared
    @AppStorage("welcomed") private var welcomed = false
    @AppStorage("scheme") private var scheme = 0
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @UIApplicationDelegateAdaptor(NotificationDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            Group {
                if store.loadFailed {
                    ContentUnavailableView {
                        Label("Daten nicht lesbar", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("Die Originaldatei bleibt unverändert.")
                    } actions: {
                        Button("Erneut versuchen") { store.restoreLocalPlan() }
                        if store.owner != nil {
                            Button("Abmelden") {
                                Task { try? await store.disconnect(delete: false) }
                            }
                        }
                    }
                } else if welcomed { MainTabs() }
                else { Welcome { welcomed = true } }
            }
            .modifier(PrivacyCover())
            .animation(reduced ? nil : .smooth(duration: 0.32), value: welcomed)
            .foregroundStyle(Color.ink)
            .tint(Color.ink)
            .environment(store)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .preferredColorScheme(scheme == 0 ? nil : scheme == 1 ? .light : .dark)
            .onOpenURL { url in
                guard let route = AppRoute(url) else { return }
                welcomed = true
                store.route(route)
            }
            .onChange(of: delegate.destination) {
                if let url = delegate.destination, let route = AppRoute(url) { store.route(route); delegate.destination = nil }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                store.rollDay()
            }
            .onReceive(NotificationCenter.default.publisher(for: ASAuthorizationAppleIDProvider.credentialRevokedNotification)) { _ in
                Task { await store.checkAppleCredential() }
            }
            .task(id: phase) {
                guard phase == .active else { return }
                #if DEBUG
                if NSClassFromString("XCTestCase") != nil { return }
                #endif
                if store.loadFailed { store.restoreLocalPlan() }
                guard !store.loadFailed else { return }
                await store.checkAppleCredential()
                store.rollDay()
                Task { try? await store.purchases.load() }
                await store.refresh()
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(60)) } catch { break }
                    if !Calendar.current.isDateInToday(store.today) { store.rollDay() }
                    await store.purchases.recheck()
                    if store.owner != nil { await store.refresh() }
                }
            }
        }
    }
}

final class NotificationDelegate: NSObject, UIApplicationDelegate, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var destination: URL?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier
        let route = id.contains(".task.") ? "item/" + String(id.split(separator: ".").last ?? "") : id.contains("timer") ? "focus" : "today"
        await MainActor.run { self.destination = URL(string: "noyro://" + route) }
    }
}

struct MainTabs: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage("haptics") private var haptics = true
    var body: some View {
        @Bindable var model = store
        TabView(selection: $model.tab) {
            Tab("Heute", systemImage: "sun.max", value: Page.today) { TodayView() }
            Tab("Fokus", systemImage: "timer", value: Page.focus) { FocusView() }
            Tab("Inbox", systemImage: "tray", value: Page.inbox) { InboxView() }
        }
        .tabViewStyle(.tabBarOnly)
        .tabBarMinimizeBehavior(.onScrollDown)
        .animation(reduced ? nil : .snappy(duration: 0.34), value: store.plan.items)
        .sensoryFeedback(.success, trigger: store.feedback) { _,_ in haptics }
        .sensoryFeedback(.selection, trigger: store.tab) { _,_ in haptics }
        .overlay(alignment: .top) {
            if let toast = store.toast {
                Text(toast).font(.subheadline.weight(.medium)).padding(.horizontal, 18).padding(.vertical, 12)
                    .glassEffect().allowsHitTesting(false).transition(.opacity)
            }
        }.animation(reduced ? nil : .smooth, value: store.toast)
        .sheet(item: $model.sheet) { sheet in
            Group {
                switch sheet {
                case .editor(let item): Editor(item: item, existing: store.plan.item(item.id) != nil)
                case .settings: SettingsView()
                case .choose(let day): DayChooser(date: day)
                }
            }.modifier(PrivacyCover())
        }
        .alert("NOYRO", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
        .confirmationDialog("Laufenden Fokus ersetzen?", isPresented: Binding(
            get: { store.pendingStart != nil }, set: { if !$0 { store.pendingStart = nil } }
        ), titleVisibility: .visible, presenting: store.pendingStart) { session in
            Button("Neuen Fokus starten") { store.launch(session) }
            Button("Zum laufenden Fokus") { store.tab = .focus }
            Button("Abbrechen", role: .cancel) {}
        }
    }
}

struct Welcome: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var writing = false
    @State private var title = ""
    @FocusState private var focused: Bool
    var finish: () -> Void
    var body: some View {
        VStack {
            HStack {
                Image("Brand").renderingMode(.template).resizable().scaledToFit().frame(height: 32)
                    .accessibilityLabel("NOYRO")
                Spacer()
                Button("Überspringen", action: finish).font(.subheadline).frame(minHeight: 44)
            }.padding(.top, 8)
            ScrollView {
                VStack(spacing: 24) {
                    if writing {
                        Text("Was zählt heute zuerst?").font(.largeTitle.bold()).frame(maxWidth: .infinity, alignment: .leading)
                        TextField("Eine Sache reicht", text: $title).focused($focused)
                            .padding(18).card(18).submitLabel(.done).onSubmit(save)
                        ForEach(["Wasser trinken", "Schreibtisch aufräumen", "Eine Mail beantworten"], id: \.self) { idea in
                            Button { title = idea } label: {
                                Label(idea, systemImage: "plus").frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    } else {
                        BrandCore(size: 244).padding(.bottom, 20)
                        Text("Dein Tag in\n3 Dingen.").font(.system(size: 45, weight: .bold)).tracking(-1.6)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                }.padding(.vertical, 24).frame(maxWidth: .infinity)
                    .containerRelativeFrame(.vertical) { height, _ in max(height, writing ? 355 : 475) }
            }.scrollBounceBehavior(.basedOnSize)
            HStack(spacing: 5) {
                ForEach([false,true], id: \.self) { active in
                    Capsule().fill(active == writing ? Color.ink : Color.hairline)
                        .frame(width: active == writing ? 20 : 6, height: 6)
                }
            }.padding(16).accessibilityHidden(true)
            Button(writing ? (trimmed.isEmpty ? "Später festlegen" : "Für heute setzen") : "Weiter") {
                if writing { save() }
                else { writing = true; focused = true }
            }.buttonStyle(MainButton()).padding(.bottom, 16)
        }.pageWidth().background(Color.canvas.ignoresSafeArea())
            .animation(reduced ? nil : .smooth, value: writing)
    }
    private var trimmed: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func save() {
        if !trimmed.isEmpty {
            guard store.save(NoyroItem(title: trimmed, day: store.today)) else { return }
        }
        finish()
    }
}

private struct PrivacyCover: ViewModifier {
    @Environment(\.scenePhase) private var phase
    func body(content: Content) -> some View {
        content.overlay {
            if phase != .active {
                Color.canvas.ignoresSafeArea().overlay {
                    Image("Mark").resizable().scaledToFit().frame(width: 62)
                }.accessibilityHidden(true)
            }
        }
    }
}
