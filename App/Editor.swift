import SwiftUI

struct Editor: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("taskAlerts") private var alerts = false
    @State private var draft: NoyroItem
    @State private var expanded: Bool
    @State private var showDate = false
    @State private var confirmDelete = false
    @State private var problem: String?
    @State private var requesting = false
    @FocusState private var field: UUID?
    private let existing: Bool
    @State private var contentHeight: CGFloat = 157
    @State private var headerHeight: CGFloat = 65

    init(item: NoyroItem, existing: Bool) {
        self.existing = existing
        _draft = State(initialValue: item)
        _expanded = State(initialValue: existing)
    }
    private var thought: Bool { !existing && store.tab == .inbox }
    private var title: String { draft.title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var allowed: Bool {
        guard let day = draft.day else { return true }
        return draft.done || store.plan.hasSpace(on: day, excluding: draft.id)
    }
    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 7) {
                Capsule().fill(.secondary.opacity(0.5)).frame(width: 36, height: 5)
                HStack {
                    Button("Abbrechen", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                    Spacer()
                    Text(existing ? "Bearbeiten" : thought ? "Gedanke" : "Neu").font(.headline)
                    Spacer()
                    Button("Speichern", systemImage: "checkmark", action: save)
                        .labelStyle(.iconOnly).buttonStyle(.glassProminent).buttonBorderShape(.circle)
                        .controlSize(.large).tint(Color.active).foregroundStyle(Color.onActive)
                        .disabled(title.isEmpty || !allowed || requesting)
                }
            }
            .padding(.top, 6)
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { drag in
                let delta = drag.translation
                guard !requesting, delta.height > 32, delta.height > abs(delta.width) else { return }
                dismiss()
            })
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
            ScrollView {
                VStack(alignment: .leading, spacing: expanded ? 18 : 10) {
                    TextField(thought ? "Was geht dir durch den Kopf?" : "Was möchtest du tun?", text: $draft.title, axis: .vertical)
                        .lineLimit(1...(expanded ? 10 : 3))
                        .font(.title3.weight(.semibold)).focused($field, equals: draft.id)
                        .frame(minHeight: 44)
                    if existing {
                        Button {
                            draft.completedAt = draft.done ? nil : .now
                            if !draft.done, let date = draft.day, date < store.today { draft.move(to: nil) }
                            save()
                        } label: {
                            Label(draft.done ? "Wieder öffnen" : "Erledigt", systemImage: draft.done ? "arrow.uturn.backward" : "checkmark.circle")
                        }.buttonStyle(.glass).disabled(title.isEmpty || requesting)
                    }
                    choices
                    if !allowed {
                        Text(thought ? "Tag voll. Wähle im Kalender einen anderen Tag oder „Ohne Datum“." : "Drei Dinge sind schon geplant. Wähle einen anderen Tag oder die Inbox.")
                            .font(.subheadline).foregroundStyle(Color.muted)
                    }
                    if expanded {
                        details
                    }
                }
                .padding(.bottom, expanded ? 26 : 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(expanded ? .interactively : .never)
        }
        .padding(.horizontal, 20)
        .interactiveDismissDisabled(requesting)
        .presentationBackground(Color.panel.opacity(0.97))
        .presentationDetents([expanded ? .large : .height(ceil(headerHeight + contentHeight + 8))])
        .onChange(of: allowed) { if !allowed { expanded = true; field = nil } }
        .sheet(isPresented: $showDate) { ScheduleSheet(item: $draft, today: store.today) }
        .presentationDragIndicator(.hidden)
        .animation(.smooth(duration: 0.24), value: expanded)
        .onAppear { if !existing { field = draft.id } }
        .confirmationDialog("Aufgabe löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                guard var current = store.plan.item(draft.id) else { dismiss(); return }
                current.deletedAt = .now
                if store.save(current) { dismiss() }
            }
        }
        .alert("NOYRO", isPresented: Binding(get: { problem != nil }, set: { _ in problem = nil })) {
            Button("OK") {}
        } message: { Text(problem ?? "") }
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !thought {
                HStack(spacing: 6) {
                    chip("Heute", active: draft.day == store.today) { draft.move(to: store.today) }
                    chip("Morgen", active: draft.day == store.today.shifted(1)) { draft.move(to: store.today.shifted(1)) }
                    chip("Inbox", active: draft.day == nil) { draft.move(to: nil) }
                }
            }
            if thought || expanded {
                CategoryStrip(selection: $draft.categoryID, beforePresent: { field = nil },
                              afterPresent: { if !expanded && title.isEmpty { field = draft.id } })
            }
            HStack(spacing: 8) {
                Button {
                    field = nil
                    showDate = true
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "calendar")
                        Text(scheduleTitle)
                        if draft.reminderAt != nil { Image(systemName: "bell.fill").font(.caption) }
                    }.font(.subheadline.weight(.medium)).padding(.horizontal, 13)
                        .frame(minHeight: 44).background(Color.inset, in: Capsule())
                }.buttonStyle(.plain).accessibilityHint("Datum, Uhrzeit und Erinnerung wählen")
                if !expanded {
                    Button { expanded = true; field = nil } label: {
                        Label("Details", systemImage: "slider.horizontal.3")
                            .font(.subheadline.weight(.medium)).padding(.horizontal, 12)
                            .frame(minHeight: 44).background(Color.inset, in: Capsule())
                    }.buttonStyle(.plain).accessibilityHint("Dauer und Schritte")
                }
            }
        }
    }

    private var scheduleTitle: String {
        if let time = draft.eventTime { return time.dateText("d. MMM · HH:mm") }
        guard let day = draft.day else { return "Datum & Uhrzeit" }
        if !thought && (day == store.today || day == store.today.shifted(1)) { return "Datum & Uhrzeit" }
        return day.dateText("d. MMM yyyy")
    }

    private func chip(_ value: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(value).font(.subheadline.weight(.medium)).padding(.horizontal, 13).frame(minHeight: 44)
                .foregroundStyle(active ? Color.onActive : Color.ink)
                .background(active ? Color.active : Color.inset, in: Capsule())
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
    }

    @ViewBuilder private var details: some View {
        Text("Dauer").kicker()
        DurationPicker(minutes: $draft.minutes)
        Text("Schritte").kicker()
        ForEach($draft.steps) { $step in
            HStack {
                Check(checked: step.done, label: step.title, size: 22) { step.done.toggle() }
                TextField("Nächster Schritt", text: $step.title).focused($field, equals: step.id)
                    .submitLabel(.next).onSubmit(addStep)
                Button { let id = step.id; draft.steps.removeAll { $0.id == id } } label: {
                    Image(systemName: "minus.circle").frame(width: 44, height: 44)
                }.accessibilityLabel("Schritt entfernen")
            }
        }
        Button("Schritt hinzufügen", systemImage: "plus", action: addStep).frame(minHeight: 44)
        if existing {
            Divider()
            Button("Aufgabe löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                .frame(minHeight: 44)
        }
    }

    private func addStep() {
        let step = StepItem(title: "")
        draft.steps.append(step)
        field = step.id
    }

    private func save() {
        guard !title.isEmpty, allowed, !requesting else { return }
        if existing && store.plan.item(draft.id) == nil { problem = "Aufgabe wurde bereits gelöscht."; return }
        draft.title = title
        draft.steps.removeAll { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let original = store.plan.item(draft.id)
        let changed = draft.reminderAt != original?.reminderAt
        let owner = store.owner
        requesting = true
        Task {
            defer { requesting = false }
            if let time = draft.reminderAt, changed, !draft.done {
                guard time > Date.now else { problem = "Die Erinnerung liegt in der Vergangenheit. Ändere die Uhrzeit oder den Vorlauf."; return }
                let ok = await store.authorize()
                guard owner == store.owner else { return }
                guard ok else {
                    problem = "Erlaube Mitteilungen in den iOS-Einstellungen oder deaktiviere die Erinnerung."
                    return
                }
                alerts = true
            }
            guard owner == store.owner else { return }
            guard original == store.plan.item(draft.id) else {
                problem = "Die Aufgabe wurde inzwischen geändert. Öffne sie bitte erneut."
                return
            }
            if store.save(draft) {
                store.feedback += 1
                dismiss()
                if !existing { store.show(draft.day == nil ? "In der Inbox" : "Eingeplant") }
            } else { problem = store.message; store.message = nil }
        }
    }
}
