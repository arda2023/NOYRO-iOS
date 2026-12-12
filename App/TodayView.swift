import SwiftUI

struct TodayView: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var tasks: [NoyroItem] { store.plan.on(store.day) }
    private var isToday: Bool { store.today == store.day }
    private var first: NoyroItem? { tasks.first { !$0.done } }
    private var later: [NoyroItem] { tasks.filter { $0.id != first?.id } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                if !store.solo { DayStrip() }
                if let session = store.plan.session, !store.solo, first?.id != session.itemID || session.itemID == nil {
                    Button { store.tab = .focus } label: {
                        HStack {
                            Label(store.plan.item(session.itemID)?.title ?? "Freier Fokus", systemImage: "timer")
                                .lineLimit(1)
                            Spacer()
                            if let end = session.end, end > .now {
                                Text(timerInterval: min(Date.now, end)...end, countsDown: true).monospacedDigit().frame(width: 76)
                            } else { Text(session.end == nil ? "Pausiert" : "Fertig") }
                            Image(systemName: "chevron.right").font(.caption)
                        }.font(.subheadline.weight(.medium)).padding(.horizontal, 16).frame(minHeight: 50)
                            .background(Color.inset, in: Capsule())
                    }.buttonStyle(.plain)
                }
                if let first {
                    Hero(item: first, today: isToday)
                        .id(first.id).transition(.opacity.combined(with: .scale(scale: reduced ? 1 : 0.97)))
                } else {
                    VStack(spacing: 16) {
                        BrandCore(size: 128)
                        Text(tasks.isEmpty ? (isToday ? "Was zählt heute?" : "Noch nichts geplant") : "Alles geschafft.")
                            .font(.title2.bold())
                        if tasks.isEmpty {
                            Button("Aufgabe hinzufügen", systemImage: "plus", action: add)
                                .buttonStyle(MainButton(wide: false))
                        }
                    }.frame(maxWidth: .infinity).padding(.vertical, 36)
                }
                if !store.solo {
                    if !later.isEmpty {
                        VStack(alignment: .leading, spacing: 9) {
                            Text(later.contains { !$0.done } ? "Danach" : "Erledigt").kicker().padding(.leading, 4)
                            ForEach(later) { item in
                                TaskRow(item: item).contextMenu {
                                    Button("In die Inbox", systemImage: "tray") { store.move(item, to: nil) }
                                }
                            }
                        }
                    }
                    if tasks.count < 3 && !tasks.isEmpty {
                        Button(action: add) {
                            Label("Aufgabe wählen", systemImage: "plus")
                                .font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, minHeight: 52)
                                .overlay(RoundedRectangle(cornerRadius: 18)
                                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
                                    .foregroundStyle(Color.muted.opacity(0.55)))
                        }.buttonStyle(.plain)
                    }
                    if isToday && store.ritual.enabled && !store.ritual.title.isEmpty && store.ritual.completedDay != store.today.dateText("yyyy-MM-dd") {
                        HStack {
                            Image(systemName: "leaf")
                            Text(store.ritual.title).font(.headline)
                            Spacer()
                            Button("Auslassen") { store.ritual.completedDay = store.today.dateText("yyyy-MM-dd") }.font(.subheadline)
                            Check(checked: false, label: store.ritual.title) {
                                store.ritual.completedDay = store.today.dateText("yyyy-MM-dd")
                                store.feedback += 1
                                store.show("Für heute erledigt")
                            }
                        }.padding(.leading, 16).padding(8).background(Color.inset, in: .rect(cornerRadius: 20))
                    }
                } else {
                    Button("Alles zeigen") { store.solo = false }.buttonStyle(.glass)
                        .frame(maxWidth: .infinity)
                }
            }.pageWidth().padding(.top, 14).padding(.bottom, 94)
        }.background(Color.canvas.ignoresSafeArea())
            .floatingCapture {
                let day = store.plan.hasSpace(on: store.day) ? store.day : nil
                store.sheet = .editor(NoyroItem(title: "", day: day))
            }
            .animation(reduced ? nil : .smooth(duration: 0.3), value: store.solo)
            .animation(reduced ? nil : .snappy(duration: 0.25), value: store.day)
    }

    private func add() {
        if store.plan.visible.contains(where: { $0.day == nil && !$0.done }) { store.sheet = .choose(store.day) }
        else { store.sheet = .editor(NoyroItem(title: "", day: store.day)) }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.day.dateText("d. MMMM")).kicker()
                Text(isToday ? "Heute" : store.day.dateText("EEEE")).font(.largeTitle.bold()).tracking(-1)
                    .minimumScaleFactor(0.7).lineLimit(1)
            }
            Spacer(minLength: 0)
            let count = tasks.filter(\.done).count
            Orbit(size: 34, completed: count).accessibilityElement()
                .accessibilityLabel("\(count) von drei Dingen erledigt")
            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 8) {
                    GlassIcon(symbol: store.solo ? "rectangle.stack" : "scope",
                              label: store.solo ? "Alles zeigen" : "Nur eine Sache") { store.solo.toggle() }
                    GlassIcon(symbol: "gearshape", label: "Einstellungen") { store.sheet = .settings }
                }
            }
        }
    }
}

private struct DayStrip: View {
    @Environment(NoyroStore.self) private var store
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<7, id: \.self) { i in
                let date = store.today.shifted(i)
                let active = date == store.day
                Button { store.day = date } label: {
                    VStack(spacing: 5) {
                        Text(date.dateText("EE").prefix(2)).font(.caption.weight(.medium))
                        Text(date.dateText("d")).font(.headline.monospacedDigit())
                        Circle().fill(active ? Color.signal : Color.ink)
                            .frame(width: 4, height: 4).opacity(active || !store.plan.on(date).isEmpty ? 1 : 0)
                    }
                    .foregroundStyle(active ? Color.white : Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .background(active ? Color.coal : Color.clear, in: Capsule())
                    .overlay(Capsule().strokeBorder(active ? Color.muted.opacity(0.4) : .clear))
                    .contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(date.dateText("EEEE d. MMMM"))
                    .accessibilityAddTraits(active ? .isSelected : [])
            }
        }.dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

private struct Hero: View {
    @Environment(NoyroStore.self) private var store
    let item: NoyroItem
    let today: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button { store.sheet = .editor(item) } label: {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text((item.eventTime ?? .distantPast) > Date.now ? "TERMIN" : today ? "JETZT" : "ZUERST").font(.caption.bold()).tracking(1.2)
                            .foregroundStyle(Color.coal).padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Color(hex: 0xFFF6A8), in: Capsule())
                        Spacer()
                        EventLabel(item: item)
                        Label("\(item.minutes) Min", systemImage: "timer")
                    }.font(.subheadline).foregroundStyle(Color.muted)
                    Text(item.title).font(.title.bold()).tracking(-0.65)
                        .multilineTextAlignment(.leading).lineLimit(4)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if let step = item.nextStep {
                HStack(spacing: 2) {
                    Check(checked: false, label: step.title, size: 20) {
                        var changed = item
                        if let i = changed.steps.firstIndex(where: { $0.id == step.id }) {
                            changed.steps[i].done = true
                            if store.save(changed) { store.feedback += 1 }
                        }
                    }
                    Text(step.title).font(.subheadline).lineLimit(2)
                    Spacer()
                    Text("\(item.steps.filter(\.done).count)/\(item.steps.count)").font(.caption).foregroundStyle(Color.muted)
                }.padding(.leading, -10)
            }
            HStack {
                Check(checked: false, label: item.title, size: 32) { store.toggle(item) }.padding(.leading, -6)
                Spacer()
                if store.solo {
                    Button("Später") { store.move(item, to: nil) }.font(.subheadline)
                }
                let active = store.plan.session?.itemID == item.id
                Button(active ? "Zum Fokus" : store.solo ? "5 Min" : "Fokus starten", systemImage: active ? "timer" : "play.fill") {
                    if active { store.tab = .focus; return }
                    store.start(item, minutes: store.solo ? 5 : item.minutes)
                }.buttonStyle(MainButton(wide: false))
            }
        }
        .padding(20).card(26)
        .shadow(color: .black.opacity(0.035), radius: 12, y: 5)
    }
}

struct DayChooser: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var date: Date
    var body: some View {
        NavigationStack {
            List {
                Button("Neue Aufgabe", systemImage: "plus") {
                    store.sheet = .editor(NoyroItem(title: "", day: date))
                }
                ForEach(store.plan.visible.filter { !$0.done && $0.day == nil }) { item in
                    Button(item.title) { store.move(item, to: date); dismiss() }
                }
            }.navigationTitle("Aus der Inbox").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Schließen", systemImage: "xmark") { dismiss() } }
        }.presentationDetents([.medium, .large])
    }
}
