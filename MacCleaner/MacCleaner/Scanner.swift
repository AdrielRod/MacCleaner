import Foundation

struct ScanItem: Identifiable, Hashable {
    let id = UUID()
    let url: URL?
    let label: String
    let bytes: Int64
    let note: String?

    init(url: URL?, label: String, bytes: Int64, note: String? = nil) {
        self.url = url
        self.label = label
        self.bytes = bytes
        self.note = note
    }
}

struct ScanResult {
    let items: [ScanItem]
    var totalBytes: Int64 { items.reduce(0) { $0 + $1.bytes } }

    static let empty = ScanResult(items: [])
}

protocol Scanner: Sendable {
    var id: String { get }
    var name: String { get }
    var detail: String { get }
    var isReversible: Bool { get }
    func scan() async throws -> ScanResult
    func clean(_ items: [ScanItem]) async throws
}

extension Scanner {
    var isReversible: Bool { true }
}

func directorySize(_ url: URL) async -> Int64 {
    await Task.detached(priority: .utility) {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [],
            errorHandler: nil
        ) else { return 0 }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(forKeys: Set(keys))
            let size = values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0
            total += Int64(size)
        }
        return total
    }.value
}

func runCommand(_ path: String, args: [String]) async throws -> String {
    try await Task.detached(priority: .utility) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }.value
}

func trashItems(_ items: [ScanItem]) throws {
    let fm = FileManager.default
    for item in items {
        guard let url = item.url else { continue }
        var trashed: NSURL?
        try fm.trashItem(at: url, resultingItemURL: &trashed)
    }
}

func parseSizeString(_ s: String) -> Int64? {
    let trimmed = s.trimmingCharacters(in: .whitespaces)
    let pattern = #"([\d.]+)\s*([KMGT]?B)"#
    guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
          let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
          match.numberOfRanges >= 3,
          let numRange = Range(match.range(at: 1), in: trimmed),
          let unitRange = Range(match.range(at: 2), in: trimmed)
    else { return nil }

    let num = Double(trimmed[numRange]) ?? 0
    let unit = trimmed[unitRange].uppercased()
    let multiplier: Double
    switch unit {
    case "KB": multiplier = 1_000
    case "MB": multiplier = 1_000_000
    case "GB": multiplier = 1_000_000_000
    case "TB": multiplier = 1_000_000_000_000
    default:   multiplier = 1
    }
    return Int64(num * multiplier)
}
