import Foundation

struct DockerScanner: Scanner {
    let id = "docker-prune"
    let name = "Docker"
    let detail = "Stopped containers, unused images, and build cache."
    let isReversible = false

    private func dockerPath() -> String? {
        let candidates = ["/usr/local/bin/docker", "/opt/homebrew/bin/docker"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    func scan() async throws -> ScanResult {
        guard let docker = dockerPath() else { return .empty }
        let output = try await runCommand(docker, args: ["system", "df", "--format", "{{json .}}"])
        let reclaimable = parseReclaimable(from: output)
        guard reclaimable > 0 else { return .empty }
        return ScanResult(items: [
            ScanItem(url: nil, label: "Docker reclaimable space", bytes: reclaimable)
        ])
    }

    func clean(_ items: [ScanItem]) async throws {
        guard !items.isEmpty, let docker = dockerPath() else { return }
        _ = try await runCommand(docker, args: ["system", "prune", "-a", "-f"])
    }
}

private func parseReclaimable(from output: String) -> Int64 {
    var total: Int64 = 0
    for line in output.split(separator: "\n") {
        guard let data = line.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let reclaimable = dict["Reclaimable"] as? String else { continue }
        let firstToken = reclaimable.split(separator: " ").first.map(String.init) ?? reclaimable
        if let bytes = parseSizeString(firstToken) {
            total += bytes
        }
    }
    return total
}
