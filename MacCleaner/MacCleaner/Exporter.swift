import Foundation
import AppKit
import SwiftUI

enum Exporter {
    @MainActor
    static func markdown(for entries: [ScannerEntry]) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        let active = entries.filter { !$0.selectedItems.isEmpty }
        let totalBytes = active.reduce(0) { $0 + $1.selectedBytes }
        let totalItems = active.reduce(0) { $0 + $1.selectedItems.count }

        var lines: [String] = []
        lines.append("# Vemos Cleaner — itens selecionados para limpeza")
        lines.append("")
        lines.append("Exportado em \(formatter.string(from: Date()))")
        lines.append("Total: \(formatBytes(totalBytes)) em \(totalItems) iten\(totalItems == 1 ? "" : "s") · \(active.count) categoria\(active.count == 1 ? "" : "s")")
        lines.append("")

        for entry in active {
            let count = entry.selectedItems.count
            let reversibility = entry.scanner.isReversible ? "lixeira" : "permanente"
            lines.append("## \(entry.scanner.name) (\(formatBytes(entry.selectedBytes)) · \(count) iten\(count == 1 ? "" : "s"))")
            lines.append("Scanner ID: `\(entry.scanner.id)` · Reversibilidade: **\(reversibility)**")
            lines.append("")

            let sortedItems = entry.selectedItems.sorted { $0.bytes > $1.bytes }
            for item in sortedItems {
                let path = item.url?.path.replacingOccurrences(of: home, with: "~") ?? item.label
                if let note = item.note {
                    lines.append("- `\(formatBytes(item.bytes))` · \(path) — _\(note)_")
                } else {
                    lines.append("- `\(formatBytes(item.bytes))` · \(path)")
                }
            }
            lines.append("")
        }

        if active.isEmpty {
            lines.append("_Nenhum item selecionado._")
        }

        return lines.joined(separator: "\n")
    }

    static func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    @MainActor
    static func saveToFile(_ text: String, suggestedName: String = "vemos-cleaner-export.md") {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? text.write(to: url, atomically: true, encoding: .utf8)
    }
}

struct ExportMenuButton: View {
    let entries: () -> [ScannerEntry]
    var label: String = "Exportar"
    var isDisabled: Bool = false

    @State private var copied = false

    var body: some View {
        Menu {
            Button("Copiar pra área de transferência") {
                let md = Exporter.markdown(for: entries())
                Exporter.copyToClipboard(md)
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
            }
            Button("Salvar como arquivo…") {
                let md = Exporter.markdown(for: entries())
                Exporter.saveToFile(md)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: copied ? "checkmark" : "square.and.arrow.up")
                    .font(.system(size: 12, weight: .medium))
                Text(copied ? "Copiado" : label)
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundStyle(Theme.Color.textPrimary)
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(Theme.Color.track)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.4 : 1)
    }
}
