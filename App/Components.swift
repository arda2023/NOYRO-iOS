import SwiftUI

extension View {
    func kicker() -> some View {
        font(.caption.weight(.semibold)).tracking(1.3).textCase(.uppercase).foregroundStyle(Color.muted)
    }
    func card(_ radius: CGFloat = 22) -> some View {
        background(Color.panel, in: .rect(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.hairline, lineWidth: 0.6))
    }
    func pageWidth() -> some View {
        frame(maxWidth: 620).padding(.horizontal, 20).frame(maxWidth: .infinity)
    }
    func floatingCapture(_ action: @escaping () -> Void) -> some View {
        overlay(alignment: .bottomTrailing) {
            Button(action: action) {
                Image(systemName: "plus").font(.title2.weight(.semibold))
                    .foregroundStyle(Color.coal).frame(width: 56, height: 56)
                    .glassEffect(.regular.tint(Color.signal).interactive(), in: .circle)
            }.buttonStyle(.plain).accessibilityLabel("Neue Aufgabe")
                .padding(.trailing, 22).padding(.bottom, 14)
        }
    }
}

struct BrandCore: View {
    let size: CGFloat
    var body: some View {
        Orbit(size: size, decorative: true)
            .overlay {
                Image("Mark").renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Color.ink).frame(width: size * 0.31)
            }
            .accessibilityHidden(true)
    }
}

struct MainButton: ButtonStyle {
    var wide = true
    var solar = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(wide ? .headline : .subheadline.weight(.semibold))
            .padding(.horizontal, wide ? 22 : 18).padding(.vertical, 10)
            .frame(maxWidth: wide ? .infinity : nil, minHeight: wide ? 54 : 44)
            .foregroundStyle(solar ? Color.coal : Color.onActive)
            .background(solar ? Color.signal : Color.active, in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.85 : 1) : 0.42)
            .scaleEffect(configuration.isPressed && !reduced ? 0.96 : 1)
            .animation(reduced ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct GlassIcon: View {
    let symbol: String
    let label: String
    var size: CGFloat = 44
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.body.weight(.medium))
                .frame(width: size, height: size)
                .glassEffect(.regular.interactive(), in: .circle)
        }.buttonStyle(.plain).accessibilityLabel(label)
    }
}

struct Check: View {
    var checked: Bool
    var label: String
    var size: CGFloat = 26
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().strokeBorder(checked ? Color.done : Color.muted.opacity(0.65), lineWidth: 1.6)
                if checked {
                    Circle().fill(Color.done)
                    Image(systemName: "checkmark").foregroundStyle(Color.panel).font(.system(size: size * 0.52, weight: .bold))
                }
            }.frame(width: size, height: size).frame(width: 44, height: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityLabel((checked ? "Wieder öffnen, " : "Erledigen, ") + label)
    }
}

struct DurationPicker: View {
    @Binding var minutes: Int
    @State private var custom = false
    var body: some View {
        ViewThatFits {
            HStack(spacing: 6) { options }
            ScrollView(.horizontal) { HStack(spacing: 6) { options } }.scrollIndicators(.hidden)
        }
        .sheet(isPresented: $custom) {
            VStack {
                HStack {
                    Text("Dauer").font(.headline)
                    Spacer()
                    Button("Fertig") { custom = false }.buttonStyle(.glass)
                }.padding(.horizontal, 22)
                Picker("Minuten", selection: $minutes) {
                    ForEach(1...180, id: \.self) { Text("\($0) Min").tag($0) }
                }.pickerStyle(.wheel)
            }.presentationDetents([.height(310)])
        }
    }
    private var options: some View {
        ForEach([5, 15, 25, 45, 0], id: \.self) { value in
            let chosen = value == minutes || (value == 0 && ![5, 15, 25, 45].contains(minutes))
            Button {
                if value == 0 { custom = true } else { minutes = value }
            } label: {
                Group {
                    if value == 0 && !chosen { Image(systemName: "slider.horizontal.3") }
                    else { Text("\(value == 0 ? minutes : value) Min").fixedSize() }
                }.font(.subheadline.weight(.medium))
                    .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 44)
                    .foregroundStyle(chosen ? Color.onActive : Color.ink)
                    .background(chosen ? Color.active : Color.inset, in: Capsule())
            }.buttonStyle(.plain)
                .accessibilityLabel(value == 0 ? "Eigene Dauer" : "\(value) Minuten")
                .accessibilityAddTraits(chosen ? .isSelected : [])
        }
    }
}

struct TaskRow: View {
    @Environment(NoyroStore.self) private var store
    let item: NoyroItem
    var inbox = false
    var body: some View {
        HStack(spacing: 6) {
            Check(checked: item.done, label: item.title) { store.toggle(item) }
            Button { store.sheet = .editor(item) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.body.weight(.medium)).strikethrough(item.done && !inbox)
                        .foregroundStyle(item.done ? Color.muted : .ink).lineLimit(3)
                    HStack(spacing: 8) {
                        EventLabel(item: item)
                        if let category = item.categoryID { CategoryBadge(category: category).lineLimit(1) }
                        if !inbox || item.day != nil { Text("\(item.minutes) Min") }
                        if !item.steps.isEmpty {
                            Label("\(item.steps.filter(\.done).count)/\(item.steps.count)", systemImage: "checklist")
                        }
                    }.font(.footnote).foregroundStyle(Color.muted)
                }.frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if !item.done {
                if inbox {
                    Menu {
                        Button("Heute", systemImage: "sun.max") { store.move(item, to: store.today) }
                        Button("Morgen", systemImage: "sunrise") { store.move(item, to: store.today.shifted(1)) }
                        Button("Bearbeiten", systemImage: "pencil") { store.sheet = .editor(item) }
                    } label: { Image(systemName: "calendar.badge.plus").frame(width: 44, height: 44) }
                    .accessibilityLabel("Einplanen")
                } else {
                    Button { store.start(item, minutes: item.minutes) } label: {
                        Image(systemName: "play.fill").font(.footnote).frame(width: 44, height: 44)
                    }.buttonStyle(.plain).accessibilityLabel("Fokus für \(item.title)")
                }
            }
        }.padding(10).card(20)
    }
}
