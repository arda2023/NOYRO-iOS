import Foundation

struct LocalVault {
    var directory: URL = URL.applicationSupportDirectory.appending(path: "Plans")
    func path(_ owner: UUID?) -> URL {
        directory.appending(path: (owner?.uuidString ?? "local") + ".json")
    }
    func read(_ owner: UUID?) throws -> Plan {
        let file = path(owner)
        do {
            let bytes = try Data(contentsOf: file)
            // Upgrade the protection class of plans saved by earlier builds.
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: file.path)
            let plan = try JSONDecoder().decode(Plan.self, from: bytes)
            guard plan.isValid else { throw CocoaError(.fileReadCorruptFile) }
            return plan
        } catch CocoaError.fileReadNoSuchFile {
            return Plan()
        }
    }
    func write(_ value: Plan, for owner: UUID?) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: path(owner), options: [.atomic, .completeFileProtection])
    }
    func remove(_ owner: UUID?) throws {
        let file = path(owner)
        do { try FileManager.default.removeItem(at: file) }
        catch CocoaError.fileNoSuchFile { return }
    }
}
