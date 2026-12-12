import SwiftUI

struct FocusView: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var ending = false
    @State private var finishedID: UUID?
    private var session: FocusSession? { store.plan.session }
    private var linked: NoyroItem? {
        let id = session == nil ? store.selection : session?.itemID
        guard let item = store.plan.item(id), !item.done else { return nil }
        return item
    }
    var body: some View {
        @Bindable var model = store
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        Text("Fokus").font(.largeTitle.bold()).tracking(-1)
                        Spacer()
                        GlassIcon(symbol: "gearshape", label: "Einstellungen") { store.sheet = .settings }
                    }
                    Spacer(minLength: 0)
                    context
                    TimelineView(.periodic(from: .now, by: session?.end == nil ? 60 : 1)) { timeline in
                        let time = session?.remaining(at: timeline.date) ?? Double(store.duration * 60)
                        let done = time <= 0
                        let portion = session.map { time / $0.duration } ?? 1
                        VStack(spacing: 30) {
                            ClockFace(seconds: Int(ceil(time)), fraction: portion,
                                      paused: session != nil && session?.end == nil,
                                      running: session?.end != nil && !done)
                                .frame(width: min(292, geo.size.width - 80), height: min(292, geo.size.width - 80))
                            if session == nil {
                                DurationPicker(minutes: $model.duration)
                                Button("Fokus starten", systemImage: "play.fill") {
                                    store.start(linked, minutes: store.duration)
                                }.buttonStyle(MainButton()).frame(maxWidth: 250)
                            } else if done {
                                Button(linked == nil ? "Abschließen" : "Aufgabe abhaken", systemImage: "checkmark") {
                                    store.finish(complete: linked != nil)
                                }.buttonStyle(MainButton()).frame(maxWidth: 260)
                                HStack {
                                    Button("+5 Min") { store.changeSession { $0.extend(at: .now) } }
                                    if linked != nil { Button("Offen lassen") { store.finish(complete: false) } }
                                }.buttonStyle(.glass)
                            } else { controls }
                        }
                        .onChange(of: done) {
                            if done && finishedID != session?.id { finishedID = session?.id; store.feedback += 1 }
                        }
                    }
                    Spacer(minLength: 16)
                }
                .pageWidth().padding(.vertical, 16).frame(minHeight: geo.size.height)
            }.scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.canvas.ignoresSafeArea())
        .animation(reduced ? nil : .smooth(duration: 0.32), value: session?.id)
        .confirmationDialog("Fokus beenden?", isPresented: $ending, titleVisibility: .visible) {
            if linked != nil { Button("Aufgabe abhaken") { store.finish(complete: true) } }
            Button(linked == nil ? "Beenden" : "Aufgabe offen lassen") { store.finish(complete: false) }
            Button("Abbrechen", role: .cancel) {}
        }
    }

    @ViewBuilder private var context: some View {
        if session == nil {
            Menu {
                Button("Freier Fokus", systemImage: "timer") { store.selection = nil }
                ForEach(store.plan.on(store.today).filter { !$0.done }) { item in
                    Button(item.title) { store.selection = item.id; store.duration = item.minutes }
                }
            } label: {
                HStack {
                    Text(linked?.title ?? "Freier Fokus").lineLimit(2)
                    Image(systemName: "chevron.down").font(.caption)
                }.padding(.horizontal, 12).padding(.vertical, 6)
            }.buttonStyle(.glass)
        } else {
            Text(linked?.title ?? "Freier Fokus").font(.title2.weight(.semibold))
                .multilineTextAlignment(.center).lineLimit(3)
            if let item = linked, let step = item.nextStep {
                Button {
                    var updated = item
                    if let i = updated.steps.firstIndex(where: { $0.id == step.id }) {
                        updated.steps[i].done = true
                        if store.save(updated) { store.feedback += 1 }
                    }
                } label: { Label(step.title, systemImage: "circle").lineLimit(3) }.buttonStyle(.glass)
            }
        }
    }

    private var controls: some View {
        let paused = session?.end == nil
        return GlassEffectContainer(spacing: 14) {
            HStack(spacing: 22) {
                Button { store.changeSession { $0.extend(at: .now) } } label: {
                    Text("+5").font(.headline).frame(width: 54, height: 54)
                        .glassEffect(.regular.interactive(), in: .circle)
                }.buttonStyle(.plain).accessibilityLabel("5 Minuten hinzufügen")
                Button { store.changeSession { $0.toggle(at: .now) } } label: {
                    Image(systemName: paused ? "play.fill" : "pause.fill").font(.title2)
                        .foregroundStyle(Color.onActive).frame(width: 74, height: 74)
                        .background(Color.active, in: .circle).contentTransition(.symbolEffect(.replace))
                }.buttonStyle(.plain).accessibilityLabel(paused ? "Fortsetzen" : "Pause")
                GlassIcon(symbol: "checkmark", label: "Fokus beenden", size: 54) { ending = true }
            }
        }
    }
}

private struct ClockFace: View {
    let seconds: Int
    let fraction: Double
    let paused: Bool
    let running: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    var body: some View {
        GeometryReader { geo in
            let side = geo.size.width
            let radius = (side - 16) / 2
            ZStack {
                Circle().fill(RadialGradient(colors: [.signal.opacity(running ? 0.26 : 0.10), .clear],
                                             center: .center, startRadius: 0, endRadius: radius))
                ForEach([0.78, 0.56], id: \.self) { f in
                    Circle().stroke(Color.ink.opacity(0.10), lineWidth: 1).scaleEffect(f)
                }
                ForEach(0..<60, id: \.self) { i in
                    Capsule().fill(Color.muted.opacity(i % 5 == 0 ? 0.62 : 0.3))
                        .frame(width: i % 5 == 0 ? 2 : 1, height: i % 5 == 0 ? 8 : 4)
                        .offset(y: -radius + 18).rotationEffect(.degrees(Double(i)*6))
                }
                Circle().stroke(Color.hairline, lineWidth: 14).padding(8)
                Circle().trim(from: 0, to: seconds == 0 ? 1 : fraction)
                    .stroke(seconds == 0 ? Color.done : Color.active, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .padding(8).rotationEffect(.degrees(-90))
                Circle().fill(Color.signal).frame(width: 10, height: 10).offset(y: -radius)
                    .rotationEffect(.degrees(fraction * 360))
                VStack(spacing: 6) {
                    Text(seconds == 0 ? "Geschafft" : String(format: "%02d:%02d", seconds/60, seconds%60))
                        .font(.system(size: side * 0.175, weight: .medium).monospacedDigit())
                        .tracking(-1.6).lineLimit(1).minimumScaleFactor(0.55).frame(width: side * 0.62)
                        .contentTransition(.numericText(countsDown: true))
                    if paused { Text("Pausiert").font(.subheadline).foregroundStyle(Color.muted) }
                }
            }.animation(reduced ? nil : .linear(duration: 0.28), value: seconds)
        }
        .accessibilityElement(children: .combine)
    }
}
