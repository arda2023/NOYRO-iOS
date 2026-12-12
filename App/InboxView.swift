import SwiftUI

struct InboxView: View {
    @Environment(NoyroStore.self) private var store
    @State private var history = false
    @State private var managing = false
    @State private var search = ""
    @State private var category: CategoryID?
    private var results: [NoyroItem] {
        store.plan.visible.filter {
            $0.done == history && (category == nil || $0.categoryID == category) && (search.isEmpty || $0.title.localizedStandardContains(search) ||
                 $0.steps.contains(where: { $0.title.localizedStandardContains(search) }))
        }.sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("Ansicht", selection: $history) {
                        Text("Offen").tag(false)
                        Text("Verlauf").tag(true)
                    }.pickerStyle(.segmented)
                    CategoryStrip(selection: $category, filter: true)
                    if results.isEmpty {
                        VStack(spacing: 18) {
                            BrandCore(size: 116)
                            Text(!search.isEmpty || category != nil ? "Keine Treffer" : history ? "Noch nichts abgehakt" : "Inbox ist leer")
                                .font(.title3.bold())
                            if !history && search.isEmpty {
                                Button("Gedanke festhalten", systemImage: "plus", action: add)
                                    .buttonStyle(MainButton(wide: false))
                            }
                        }.padding(.top, 60)
                    } else {
                        let groups = Dictionary(grouping: results) { item in
                            if !history && item.day == nil && item.returnedFrom.map(Calendar.current.isDateInYesterday) == true {
                                return store.today.shifted(-1)
                            }
                            return (history ? item.completedAt : item.day).map { Calendar.current.startOfDay(for: $0) } ?? Date.distantPast
                        }
                        LazyVStack(alignment: .leading, spacing: 9) {
                            ForEach(groups.keys.sorted(by: { history ? $0 > $1 : $0 < $1 }), id: \.self) { date in
                                Text(label(date)).kicker().padding(.top, 8)
                                ForEach(groups[date] ?? []) { item in
                                    TaskRow(item: item, inbox: true).contextMenu {
                                        if !item.done {
                                            if item.day != nil {
                                                Button("In die Inbox", systemImage: "tray") { store.move(item, to: nil) }
                                            }
                                            Button("Fokus starten", systemImage: "play") { store.start(item, minutes: item.minutes) }
                                        }
                                        Button("Bearbeiten", systemImage: "pencil") { store.sheet = .editor(item) }
                                    }
                                }
                            }
                        }
                    }
                }.pageWidth().padding(.top, 8).padding(.bottom, 110)
            }
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("Inbox")
            .sheet(isPresented: $managing) { CategoryManager() }
            .onChange(of: store.owner) {
                category = nil
                search = ""
                managing = false
            }
            .toolbar {
                Button("Kategorien", systemImage: "tag") { managing = true }
                Button("Einstellungen", systemImage: "gearshape") { store.sheet = .settings }
            }
            .searchable(text: $search, prompt: "Aufgaben und Schritte")
            .scrollDismissesKeyboard(.interactively)
            .floatingCapture(add)
        }
    }
    private func label(_ date: Date) -> String {
        if date == .distantPast { return "Jederzeit" }
        if Calendar.current.isDateInToday(date) { return "Heute" }
        if Calendar.current.isDateInYesterday(date) { return history ? "Gestern" : "Von gestern" }
        return date.dateText("d. MMMM yyyy")
    }
    private func add() {
        search = ""
        history = false
        var draft = NoyroItem(title: "")
        draft.categoryID = category
        store.sheet = .editor(draft)
        category = nil
    }
}
