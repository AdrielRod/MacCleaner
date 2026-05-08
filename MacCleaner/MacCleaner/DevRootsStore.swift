import Foundation
import AppKit
import SwiftUI

@MainActor
final class DevRootsStore: ObservableObject {
    static let shared = DevRootsStore()

    private static let defaultsKey = "vemos.devRoots"

    @Published private(set) var roots: [URL]

    private init() {
        let paths = UserDefaults.standard.stringArray(forKey: Self.defaultsKey) ?? []
        self.roots = paths
            .map { URL(fileURLWithPath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    var isEmpty: Bool { roots.isEmpty }

    func snapshot() -> [URL] { roots }

    func add(_ url: URL) {
        let normalized = url.standardizedFileURL
        guard !roots.contains(normalized) else { return }
        roots.append(normalized)
        persist()
    }

    func remove(_ url: URL) {
        roots.removeAll { $0.standardizedFileURL == url.standardizedFileURL }
        persist()
    }

    @discardableResult
    func presentPicker() -> [URL] {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.prompt = "Adicionar"
        panel.message = "Selecione pastas onde estão seus projetos. Vemos vai procurar node_modules antigos dentro delas."
        guard panel.runModal() == .OK else { return [] }
        for url in panel.urls { add(url) }
        return panel.urls
    }

    private func persist() {
        UserDefaults.standard.set(roots.map { $0.path }, forKey: Self.defaultsKey)
    }
}
