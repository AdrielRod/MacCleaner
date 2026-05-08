import Foundation

struct XcodeDerivedDataScanner: Scanner {
    let id = "xcode-deriveddata"
    let name = "Xcode DerivedData"
    let detail = "Build intermediates Xcode regenerates as needed."

    private var rootURL: URL {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Developer/Xcode/DerivedData")
    }

    func scan() async throws -> ScanResult {
        let fm = FileManager.default
        guard fm.fileExists(atPath: rootURL.path) else { return .empty }

        let children = try fm.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )

        var items: [ScanItem] = []
        for url in children {
            let name = url.lastPathComponent
            if name.hasPrefix("Unsaved_Xcode_Document-") { continue }
            let bytes = await directorySize(url)
            guard bytes > 0 else { continue }
            let note: String? = name.hasSuffix(".noindex")
                ? "Compartilhado entre projetos — limpar deixa o próximo build de qualquer projeto mais lento."
                : nil
            items.append(ScanItem(url: url, label: name, bytes: bytes, note: note))
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        try trashItems(items)
    }
}
