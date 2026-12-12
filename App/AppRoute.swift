import Foundation

enum AppRoute: Equatable {
    case today, capture, focus(UUID?), item(UUID)

    init?(_ url: URL) {
        guard url.scheme == "noyro", url.user == nil, url.password == nil, url.port == nil,
              url.query == nil, url.fragment == nil, let host = url.host else { return nil }
        let path = url.path(percentEncoded: true)
        switch (host, path) {
        case ("today", ""): self = .today
        case ("capture", ""): self = .capture
        case ("focus", ""): self = .focus(nil)
        default:
            guard path.first == "/", let id = UUID(uuidString: String(path.dropFirst())) else { return nil }
            if host == "item" { self = .item(id) }
            else if host == "focus" { self = .focus(id) }
            else { return nil }
        }
    }
}
