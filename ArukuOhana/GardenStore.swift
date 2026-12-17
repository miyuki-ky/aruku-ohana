import Foundation

/// お花の記録をiPhoneの中に保存する。iCloudバックアップをオンにしていれば、記録も一緒にバックアップされる
struct GardenStore {
    private var file: URL {
        URL.applicationSupportDirectory.appendingPathComponent("garden.json")
    }

    func load() -> Any? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        if let state = try? JSONSerialization.jsonObject(with: data) { return state }
        // 壊れていたら上書きせず、別名で残しておく
        let spare = file.deletingLastPathComponent().appendingPathComponent("garden-broken-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: file, to: spare)
        return nil
    }

    func save(_ text: String) {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: file, options: .atomic)
        } catch {
            print("保存できませんでした: \(error)")
        }
    }
}
