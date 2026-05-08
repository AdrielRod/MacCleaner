import Foundation

struct HomebrewScanner: Scanner {
    let id = "homebrew-cleanup"
    let name = "Homebrew Cleanup"
    let detail = "Old formula versions and stale download caches."
    let isReversible = false

    private func brewPath() -> String? {
        let candidates = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    func scan() async throws -> ScanResult {
        guard let brew = brewPath() else { return .empty }
        let output = try await runCommand(brew, args: ["cleanup", "-s", "-n"])
        guard let bytes = parseFreedBytes(from: output), bytes > 0 else { return .empty }
        return ScanResult(items: [
            ScanItem(url: nil, label: "Homebrew caches and old versions", bytes: bytes)
        ])
    }

    func clean(_ items: [ScanItem]) async throws {
        guard !items.isEmpty, let brew = brewPath() else { return }
        _ = try await runCommand(brew, args: ["cleanup", "-s"])
    }
}

private func parseFreedBytes(from output: String) -> Int64? {
    guard let approxRange = output.range(of: "approximately", options: .caseInsensitive) else { return nil }
    let tail = String(output[approxRange.upperBound...])
    return parseSizeString(tail)
}
