import SwiftUI

extension ItemCategory {
    var tint: Color {
        switch self {
        case .idea: .pair(0xBE8500, 0xFFE565)
        case .work: .pair(0x3976C8, 0x85B5FB)
        case .personal: .pair(0x9861B5, 0xD6A9FF)
        case .errands: .pair(0x318265, 0x80DAB3)
        case .learning: .pair(0xC35E35, 0xFF996F)
        }
    }
}

struct EventLabel: View {
    let item: NoyroItem
    var body: some View {
        if let time = item.eventTime {
            Label(time.dateText("HH:mm"), systemImage: item.reminderAt == nil ? "clock" : "bell.fill")
                .monospacedDigit().fixedSize()
        }
    }
}

struct ScheduleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var item: NoyroItem
    let today: Date
    @State private var date: Date
    @State private var timed: Bool
    @State private var offset: Int?
    private let options = [0, 5, 10, 15, 30, 60, 120, 1440]

    init(item: Binding<NoyroItem>, today: Date) {
        _item = item
        self.today = today
        let draft = item.wrappedValue
        let day = draft.day ?? today
        let next = Date(timeIntervalSince1970: ceil((Date.now.timeIntervalSince1970 + 3600) / 900) * 900)
        let suggested = day == today ? next : Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
        _date = State(initialValue: draft.eventTime ?? (Calendar.current.isDate(suggested, inSameDayAs: day) ? suggested : day))
        _timed = State(initialValue: draft.eventTime != nil)
        _offset = State(initialValue: draft.leadMinutes)
    }

    private var result: NoyroItem {
        var copy = item
        copy.move(to: date)
        copy.setTime(timed ? date : nil, lead: offset)
        return copy
    }

    private func label(_ minutes: Int) -> String {
        if minutes == 0 { return "Zum Termin" }
        if minutes == 1440 { return "24 Std. vorher" }
        if minutes.isMultiple(of: 60) { return "\(minutes / 60) Std. vorher" }
        return "\(minutes) Min. vorher"
    }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Datum", selection: $date, in: min(today, item.day ?? today)...,
                               displayedComponents: .date).datePickerStyle(.graphical)
                    Toggle("Uhrzeit", systemImage: "clock", isOn: $timed).tint(.done)
                        .onChange(of: timed) {
                            if timed && date <= .now && Calendar.current.isDateInToday(date) {
                                date = Date(timeIntervalSince1970: ceil((Date.now.timeIntervalSince1970 + 3600) / 900) * 900)
                            }
                        }
                    if timed {
                        DatePicker("Beginn", selection: $date, displayedComponents: .hourAndMinute)
                    }
                }
                if timed && !item.done {
                    Section {
                        Picker(selection: $offset) {
                            Text("Keine").tag(nil as Int?)
                            ForEach(options, id: \.self) { Text(label($0)).tag(Optional($0)) }
                        } label: { Label("Erinnerung", systemImage: "bell") }
                    } footer: {
                        if let alarm = result.reminderAt {
                            Text(alarm <= .now ? "Dieser Erinnerungszeitpunkt ist schon vorbei." :
                                    "Erinnerung am " + alarm.dateText("dd.MM. 'um' HH:mm"))
                        }
                    }
                }
                if item.day != nil {
                    Button("Ohne Datum") { item.move(to: nil); dismiss() }
                }
            }
            .navigationTitle("Datum & Uhrzeit").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Übernehmen", systemImage: "checkmark") { item = result; dismiss() }
                        .disabled(!item.done && result.reminderAt != item.reminderAt && (result.reminderAt ?? .distantFuture) <= .now)
                }
            }
        }.presentationDetents([.large])
    }
}
