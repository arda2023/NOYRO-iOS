import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static func pair(_ day: Int, _ night: Int) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? night : day))
        })
    }
    static let canvas = pair(0xF7F7F5, 0x0E0E0D)
    static let panel = pair(0xFFFFFF, 0x1A1A18)
    static let inset = pair(0xECECE7, 0x272724)
    static let hairline = pair(0xDDDDD5, 0x343432)
    static let ink = pair(0x141413, 0xF4F4F0)
    static let muted = pair(0x5C5C57, 0xADADA6)
    static let signal = Color(hex: 0xFFEE00)
    static let coal = Color(hex: 0x141413)
    static let active = pair(0x141413, 0xFFEE00)
    static let onActive = pair(0xFFFFFF, 0x141413)
    static let done = pair(0x2E6F56, 0x6EC4A1)
}

struct Orbit: View {
    var size: CGFloat
    var completed = 0
    var decorative = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var breathing = false

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.signal.opacity(0.52), .signal.opacity(0.13), .clear],
                                         center: .center, startRadius: 0, endRadius: size * 0.51))
                .scaleEffect(breathing ? 1.12 : 0.94)
            ForEach(0..<3) { index in
                let diameter = size * (1 - 0.22 * CGFloat(index))
                Circle().stroke(Color.ink.opacity(decorative ? 0.18 : 0.2), lineWidth: decorative ? 1 : 1.4)
                    .frame(width: diameter, height: diameter)
                if decorative {
                    Circle().fill(index == 1 ? Color.signal : Color.ink)
                        .overlay(Circle().stroke(Color.ink.opacity(0.65), lineWidth: 0.8))
                        .frame(width: size * (index == 1 ? 0.058 : 0.028))
                        .offset(y: -diameter / 2)
                        .rotationEffect(.degrees([42.0, 237.0, 136.0][index] + (breathing ? 12 : 0)))
                } else {
                    Circle().trim(from: 0, to: index < completed ? 1 : 0)
                        .stroke(Color.active, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: diameter, height: diameter)
                }
            }
            if !decorative {
                Circle().fill(Color.signal).frame(width: size * 0.26)
                    .overlay(Circle().stroke(.black.opacity(0.25), lineWidth: 1))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .onAppear {
            if decorative && !reduced {
                withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { breathing = true }
            }
        }
    }
}

extension Date {
    func dateText(_ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = format
        return f.string(from: self)
    }
    func shifted(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}
