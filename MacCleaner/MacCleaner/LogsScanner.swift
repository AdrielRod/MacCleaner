import Foundation

struct LogsScanner: Scanner {
    let id = "user-logs"
    let name = "Logs"
    let detail = "Logs em ~/Library/Logs (crash reports, simulator, dev tools)."

    private let minBytesShown: Int64 = 1_000_000

    private static let knownNotes: [String: String] = [
        "DiagnosticReports": "Crash logs do Mac e dos apps que você roda — mantenha se está debugando travamentos recentes.",
        "CoreSimulator": "Logs de Simulators iOS/watchOS — pode crescer rápido com testes.",
        "CrashReporter": "Crash logs antigos arquivados.",
        "Homebrew": "Logs de instalações/upgrades do Homebrew."
    ]

    private var rootURL: URL {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs")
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
            let bytes = await directorySize(url)
            guard bytes >= minBytesShown else { continue }
            let name = url.lastPathComponent
            items.append(ScanItem(
                url: url,
                label: name,
                bytes: bytes,
                note: Self.knownNotes[name]
            ))
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        try trashItems(items)
    }
}
