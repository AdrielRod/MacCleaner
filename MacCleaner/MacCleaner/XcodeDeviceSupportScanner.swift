import Foundation

struct XcodeDeviceSupportScanner: Scanner {
    let id = "xcode-device-support"
    let name = "Xcode Device Support"
    let detail = "Símbolos de dispositivos físicos cacheados pelo Xcode — rebaixados sob demanda na próxima conexão."

    private var roots: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let base = home.appendingPathComponent("Library/Developer/Xcode")
        return [
            base.appendingPathComponent("iOS DeviceSupport"),
            base.appendingPathComponent("watchOS DeviceSupport"),
            base.appendingPathComponent("tvOS DeviceSupport"),
            base.appendingPathComponent("macOS DeviceSupport"),
            base.appendingPathComponent("visionOS DeviceSupport")
        ]
    }

    func scan() async throws -> ScanResult {
        let fm = FileManager.default
        var items: [ScanItem] = []

        for root in roots {
            guard fm.fileExists(atPath: root.path) else { continue }
            let children = try fm.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
            let platform = root.lastPathComponent.replacingOccurrences(of: " DeviceSupport", with: "")
            for url in children {
                let bytes = await directorySize(url)
                guard bytes > 0 else { continue }
                items.append(ScanItem(
                    url: url,
                    label: "\(platform) · \(url.lastPathComponent)",
                    bytes: bytes
                ))
            }
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        try trashItems(items)
    }
}
