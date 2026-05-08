import Foundation

struct NodeModulesScanner: Scanner {
    let id = "node-modules-stale"
    let name = "Stale node_modules"
    let detail = "node_modules em projetos sem atividade há 30+ dias."

    private let stalenessDays: Double = 30

    func scan() async throws -> ScanResult {
        let roots = await MainActor.run { DevRootsStore.shared.snapshot() }
        guard !roots.isEmpty else { return .empty }

        let cutoff = Date().addingTimeInterval(-stalenessDays * 86_400)
        let home = FileManager.default.homeDirectoryForCurrentUser

        var foundDirs: [URL] = []
        for root in roots {
            foundDirs.append(contentsOf: await findNodeModules(under: root))
        }

        var items: [ScanItem] = []
        for nmURL in foundDirs {
            let parent = nmURL.deletingLastPathComponent()
            let mtime = (try? parent.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            guard mtime < cutoff else { continue }
            let bytes = await directorySize(nmURL)
            guard bytes > 0 else { continue }
            let displayPath = parent.path.replacingOccurrences(of: home.path, with: "~")
            items.append(ScanItem(url: nmURL, label: displayPath, bytes: bytes))
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        try trashItems(items)
    }
}

private func findNodeModules(under root: URL) async -> [URL] {
    await Task.detached(priority: .utility) {
        let fm = FileManager.default
        var results: [URL] = []
        let skipNames: Set<String> = ["Library", ".Trash", ".git", "Pods", ".build", "DerivedData"]
        let maxDepth = 8

        func walk(_ url: URL, depth: Int) {
            if depth > maxDepth { return }
            guard let contents = try? fm.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else { return }

            for child in contents {
                let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard values?.isDirectory == true, values?.isSymbolicLink != true else { continue }
                let name = child.lastPathComponent
                if name == "node_modules" {
                    results.append(child)
                    continue
                }
                if skipNames.contains(name) { continue }
                walk(child, depth: depth + 1)
            }
        }

        walk(root, depth: 0)
        return results
    }.value
}
