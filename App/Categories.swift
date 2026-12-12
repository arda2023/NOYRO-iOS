import SwiftUI

private extension Plan {
    func tint(for category: CategoryID) -> Color {
        switch category {
        case .preset(let value): value.tint
        case .custom(let id): Color(hex: definitions?.first { $0.id == id }?.rgb ?? 0x888888)
        }
    }
}

struct CategoryBadge: View {
    @Environment(NoyroStore.self) private var store
    let category: CategoryID
    var body: some View {
        if let name = store.plan.categoryName(category) {
            HStack(spacing: 5) {
                Circle().fill(store.plan.tint(for: category)).frame(width: 11, height: 11)
                    .overlay { Circle().strokeBorder(.primary.opacity(0.18), lineWidth: 0.6) }
                Text(name)
            }.accessibilityElement(children: .combine)
        }
    }
}

struct CategoryStrip: View {
    @Environment(NoyroStore.self) private var store
    @Binding var selection: CategoryID?
    var filter = false
    var beforePresent: () -> Void = {}
    var afterPresent: () -> Void = {}
    @State private var editing: CustomCategory?
    @AppStorage("haptics") private var haptics = true

    var body: some View {
        HStack(spacing: 8) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        if filter { option(nil) }
                        ForEach(store.plan.categories) { category in
                            option(.custom(category.id))
                                .contextMenu {
                                    Button("Bearbeiten", systemImage: "pencil") {
                                        beforePresent()
                                        editing = category
                                    }
                                }
                        }
                        ForEach(ItemCategory.allCases, id: \.self) { option(.preset($0)) }
                    }.padding(.trailing, 14)
                }
                .scrollIndicators(.hidden)
                .mask {
                    HStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 14)
                    }
                }
                .onChange(of: selection, initial: true) {
                    withAnimation(.snappy) { proxy.scrollTo(selection) }
                }
            }
            Button {
                beforePresent()
                editing = CustomCategory(name: "", rgb: 0x27A69B)
            } label: {
                Image(systemName: "plus").font(.body.weight(.medium))
                    .frame(width: 36, height: 36).background(Color.inset, in: Circle())
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("Neue Kategorie")
        }
        .onChange(of: store.plan.definitions) {
            if store.plan.categoryName(selection) == nil { selection = nil }
        }
        .sheet(item: $editing, onDismiss: afterPresent) { category in
            CategoryEditor(initial: category) { selection = .custom($0) }
        }
        .sensoryFeedback(.selection, trigger: selection) { _, _ in haptics }
    }

    private func option(_ value: CategoryID?) -> some View {
        let active = value == selection
        let color = value.map(store.plan.tint) ?? .ink
        return Button {
            selection = active ? nil : value
        } label: {
            HStack(spacing: 5) {
                if let value { CategoryBadge(category: value) }
                else { Text("Alle") }
                if active && value != nil { Image(systemName: "checkmark").font(.caption.bold()) }
            }.font(.subheadline.weight(.medium)).fixedSize().padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(active ? color.opacity(0.16) : Color.inset, in: Capsule())
                .overlay { if active { Capsule().strokeBorder(color, lineWidth: 1.5) } }
                .frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : []).id(value)
    }
}

struct CategoryManager: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing: CustomCategory?
    var body: some View {
        NavigationStack {
            List {
                Button("Neue Kategorie", systemImage: "plus") {
                    editing = CustomCategory(name: "", rgb: 0x27A69B)
                }
                if !store.plan.categories.isEmpty {
                    Section("Eigene") {
                        ForEach(store.plan.categories) { category in
                            Button { editing = category } label: {
                                HStack {
                                    CategoryBadge(category: .custom(category.id))
                                    Spacer()
                                    Image(systemName: "pencil").foregroundStyle(Color.muted)
                                }
                            }
                        }
                    }
                }
                Section("Standard") {
                    ForEach(ItemCategory.allCases, id: \.self) { CategoryBadge(category: .preset($0)) }
                }
            }
            .navigationTitle("Kategorien").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Schließen", systemImage: "xmark") { dismiss() } }
            .sheet(item: $editing) { category in CategoryEditor(initial: category) { _ in } }
        }.presentationDetents([.medium, .large])
    }
}

private struct CategoryEditor: View {
    @Environment(NoyroStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: CustomCategory
    @State private var confirmRemoval = false
    @State private var failed = false
    @FocusState private var focused: Bool
    let existing: Bool
    let saved: (UUID) -> Void
    private let colors = [(0x27A69B,"Türkis"), (0x76B041,"Grün"), (0xF5C442,"Gelb"),
                          (0xFF974E,"Orange"), (0xE56F7A,"Koralle"), (0xDB669F,"Pink"),
                          (0xAB73E5,"Violett"), (0x7978E1,"Indigo"), (0x488CE5,"Blau"),
                          (0x42BDE0,"Hellblau"), (0x958477,"Braun")]

    init(initial: CustomCategory, saved: @escaping (UUID) -> Void) {
        _draft = State(initialValue: initial)
        existing = !initial.name.isEmpty
        self.saved = saved
    }
    private var clean: CustomCategory {
        var copy = draft
        copy.name = CustomCategory.clean(draft.name)
        return copy
    }
    private var valid: Bool { store.plan.accepts(clean) }
    private var picked: Binding<Color> {
        Binding(get: { Color(hex: draft.rgb) }, set: { value in
            let rgba = value.resolve(in: EnvironmentValues())
            func channel(_ v: Float) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
            draft.rgb = channel(rgba.red) << 16 | channel(rgba.green) << 8 | channel(rgba.blue)
        })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack(spacing: 12) {
                        Circle().fill(picked.wrappedValue).frame(width: 18, height: 18)
                            .overlay { Circle().strokeBorder(.primary.opacity(0.2)) }
                        TextField("Kategoriename", text: $draft.name)
                            .focused($focused).submitLabel(.done).onSubmit { save() }
                            .onChange(of: draft.name) { draft.name = String(draft.name.prefix(32)) }
                    }.padding(16).background(Color.inset, in: .rect(cornerRadius: 16))
                    if !valid && !clean.name.isEmpty {
                        Text("Dieser Name ist schon vergeben.").font(.footnote).foregroundStyle(Color.muted)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 4)], spacing: 4) {
                        ForEach(colors, id: \.0) { rgb, name in
                            Button { draft.rgb = rgb } label: {
                                Circle().fill(Color(hex: rgb)).frame(width: 32, height: 32)
                                    .overlay {
                                        if draft.rgb == rgb {
                                            Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
                                                .foregroundStyle(Color.coal, .white).font(.body.bold())
                                        }
                                    }.frame(width: 44, height: 44).contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityLabel(name)
                                .accessibilityAddTraits(draft.rgb == rgb ? .isSelected : [])
                        }
                        ColorPicker("Eigene Farbe", selection: picked, supportsOpacity: false)
                            .labelsHidden().frame(width: 44, height: 44)
                    }
                    if existing {
                        Button("Kategorie löschen", systemImage: "trash", role: .destructive) {
                            confirmRemoval = true
                        }.frame(minHeight: 44)
                    }
                }.padding(.horizontal, 20).padding(.vertical, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle(existing ? "Kategorie bearbeiten" : "Neue Kategorie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern", systemImage: "checkmark") { save() }.disabled(!valid)
                }
            }
        }
        .presentationDetents([.height((existing ? 316 : 252) + (valid || clean.name.isEmpty ? 0 : 32))])
        .onAppear { focused = !existing }
        .confirmationDialog("Kategorie löschen? Die Aufgaben bleiben erhalten.", isPresented: $confirmRemoval,
                            titleVisibility: .visible) {
            Button("Kategorie löschen", role: .destructive) {
                if store.updateCategory(draft, remove: true) { dismiss() } else { failed = true }
            }
        }
        .alert("Kategorie konnte nicht gespeichert werden.", isPresented: $failed) { Button("OK") {} }
    }

    private func save() {
        guard valid else { return }
        guard store.updateCategory(clean) else { failed = true; return }
        if !existing { saved(draft.id) }
        dismiss()
    }
}
