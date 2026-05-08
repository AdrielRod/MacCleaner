import Foundation
import AppKit

struct UserCachesScanner: Scanner {
    let id = "user-caches"
    let name = "Application Caches"
    let detail = "Caches por app em ~/Library/Caches (caches de sistema da Apple ficam de fora)."

    private let minBytesShown: Int64 = 1_000_000

    private static let appleOnlyExactMatches: Set<String> = [
        "Animoji",
        "GeoServices",
        "FamilyCircle",
        "CloudKit",
        "FaceTime"
    ]

    private static let coveredByOtherScanners: Set<String> = [
        "Homebrew"
    ]

    private var rootURL: URL {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Caches")
    }

    func scan() async throws -> ScanResult {
        let fm = FileManager.default
        guard fm.fileExists(atPath: rootURL.path) else { return .empty }

        let children = try fm.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )

        let runningBundleIDs = await Self.runningBundleIDs()

        var items: [ScanItem] = []
        for url in children {
            let name = url.lastPathComponent
            if shouldSkip(name: name) { continue }

            var note: String?
            if name.hasSuffix(".ShipIt") {
                let baseID = String(name.dropLast(".ShipIt".count))
                if runningBundleIDs.contains(baseID) { continue }
                note = "Stage do auto-updater de \(baseID) — verifique que o app não está aplicando uma atualização."
            }

            let bytes = await directorySize(url)
            guard bytes >= minBytesShown else { continue }
            items.append(ScanItem(url: url, label: name, bytes: bytes, note: note))
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        try trashItems(items)
    }

    private func shouldSkip(name: String) -> Bool {
        if name.hasPrefix("com.apple.") { return true }
        if Self.appleOnlyExactMatches.contains(name) { return true }
        if Self.coveredByOtherScanners.contains(name) { return true }
        return false
    }

    @MainActor
    private static func runningBundleIDs() -> Set<String> {
        Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier })
    }
}
