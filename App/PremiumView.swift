import SwiftUI
import UniformTypeIdentifiers
import Charts

struct RestoreButton: View {
    @Environment(NoyroStore.self) private var store
    @State private var note: String?
    var body: some View {
        Button("Käufe wiederherstellen") {
            Task {
                do {
                    try await store.purchases.restore()
                    note = store.purchases.isPremium ? "Premium ist aktiv." : "Kein Kauf für diesen Apple Account gefunden."
                } catch { note = error.localizedDescription }
            }
        }.disabled(store.purchases.busy)
        .alert("App Store", isPresented: Binding(get: { note != nil }, set: { _ in note = nil })) {
            Button("OK") {}
        } message: { Text(note ?? "") }
    }
}

struct PremiumView: View {
    @Environment(NoyroStore.self) private var store
    @State private var notice: String?
    var body: some View {
        ScrollView {
            VStack(spacing: 21) {
                BrandCore(size: 155)
                VStack(spacing: 6) {
                    Text("NOYRO Premium").font(.largeTitle.bold()).tracking(-1).multilineTextAlignment(.center)
                    Text(store.premium ? "Freigeschaltet" : "Wähle deinen Zugang.")
                        .foregroundStyle(Color.muted)
                }
                VStack(alignment: .leading, spacing: 18) {
                    Label("Persönlicher Wochenrückblick", systemImage: "chart.bar")
                    Label("Aufgaben als Markdown exportieren", systemImage: "square.and.arrow.up")
                }.font(.body.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading).padding(20).card()
                if store.premium {
                    NavigationLink("Rückblick & Export") { ReviewView() }.buttonStyle(MainButton())
                } else {
                    if store.purchases.busy {
                        ProgressView().frame(minHeight: 54)
                    } else if !store.purchases.available.isEmpty {
                        VStack(spacing: 10) {
                            ForEach(store.purchases.available, id: \.self) { offer in
                                if let price = store.purchases.price(for: offer) {
                                    Button { purchase(offer) } label: {
                                        HStack {
                                            Text(offer.title)
                                            Spacer()
                                            Text(offer == .lifetime ? "\(price) einmalig" : "\(price) / \(offer.period)")
                                        }.font(.body.weight(.semibold))
                                    }.buttonStyle(MainButton(solar: offer == .lifetime))
                                }
                            }
                            if store.purchases.available.contains(where: { $0 != .lifetime }) {
                                Text("Abos verlängern sich zum angezeigten Preis automatisch. Bis 24 Stunden vor Ablauf im App Store kündigen.")
                                    .font(.footnote).foregroundStyle(Color.muted).padding(.top, 4)
                            }
                        }
                    } else {
                        Text("Preis derzeit nicht verfügbar").font(.subheadline).foregroundStyle(Color.muted)
                        Button("Preis erneut laden", systemImage: "arrow.clockwise") {
                            Task { try? await store.purchases.load() }
                        }.buttonStyle(.glass)
                    }
                    if store.owner == nil {
                        NavigationLink("Mit NOYRO-Konto anmelden") { AccountView() }
                            .font(.subheadline.weight(.semibold))
                    }
                }
                if let notice { Text(notice).font(.footnote) }
                RestoreButton().font(.footnote).frame(minHeight: 44)
                Divider()
                LegalLinks().font(.footnote).foregroundStyle(Color.muted)
            }.pageWidth().padding(.vertical, 16)
        }
        .background(Color.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if !store.premium && store.purchases.available.isEmpty && !store.purchases.busy {
                try? await store.purchases.load()
            }
        }
    }

    private func purchase(_ offer: PurchaseStore.Offer) {
        notice = nil
        Task {
            do {
                try await store.purchases.buy(offer)
                if store.purchases.isPremium { store.feedback += 1 }
            } catch { notice = error.localizedDescription }
        }
    }
}

struct MarkdownFile: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    var content: String
    init(_ plan: Plan) {
        content = "# NOYRO\n\n"
        for item in plan.visible.sorted(by: { $0.createdAt < $1.createdAt }) {
            let date = item.eventTime?.dateText("dd.MM.yyyy HH:mm") ?? item.day?.dateText("dd.MM.yyyy") ?? "Inbox"
            let when = date + (plan.categoryName(item.categoryID).map { " · " + $0 } ?? "")
            content += "- [\(item.done ? "x" : " ")] \(item.title) · \(when) · \(item.minutes) Min\n"
            for step in item.steps {
                content += "  - [\(step.done ? "x" : " ")] \(step.title)\n"
            }
        }
    }
    init(configuration: ReadConfiguration) throws {
        content = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self)
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(content.utf8))
    }
}

struct ReviewView: View {
    @Environment(NoyroStore.self) private var store
    @State private var offset = 0
    @State private var export = false
    @State private var error: String?
    private var start: Date { store.today.shifted(-6 + offset * 7) }
    private var finished: [NoyroItem] {
        store.plan.visible.filter {
            guard let time = $0.completedAt else { return false }
            return time >= start && time < start.shifted(7)
        }.sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }
    var body: some View {
        if store.premium {
            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        GlassIcon(symbol: "chevron.left", label: "Vorherige Woche") { offset -= 1 }
                        Spacer()
                        Text(start.dateText("dd.MM.") + " – " + start.shifted(6).dateText("dd.MM.yy")).font(.headline)
                        Spacer()
                        GlassIcon(symbol: "chevron.right", label: "Nächste Woche") { offset += 1 }.disabled(offset == 0)
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        Text("\(finished.count) erledigt").font(.title.bold())
                        Chart(0..<7, id: \.self) { i in
                            let date = start.shifted(i)
                            let count = finished.filter { Calendar.current.isDate($0.completedAt ?? .distantPast, inSameDayAs: date) }.count
                            BarMark(x: .value("Tag", date.dateText("EE")), y: .value("Erledigt", count))
                                .cornerRadius(6).foregroundStyle(Color.active)
                        }.frame(height: 155)
                    }.padding(20).card()
                    ForEach(finished) { item in
                        Label(item.title, systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button("Alle Aufgaben exportieren", systemImage: "square.and.arrow.up") { export = true }
                        .buttonStyle(MainButton())
                    if let error { Text(error) }
                }.pageWidth().padding(.vertical)
            }.background(Color.canvas.ignoresSafeArea()).navigationTitle("Rückblick")
                .fileExporter(isPresented: $export, document: MarkdownFile(store.plan), contentType: .plainText,
                              defaultFilename: "NOYRO.md") { result in
                    if case .failure(let issue) = result { error = issue.localizedDescription }
                }
        } else { ContentUnavailableView("Premium erforderlich", systemImage: "lock") }
    }
}
