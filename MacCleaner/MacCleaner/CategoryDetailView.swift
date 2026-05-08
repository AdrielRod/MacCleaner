import SwiftUI
import AppKit

struct CategoryDetailView: View {
    @ObservedObject var entry: ScannerEntry
    @EnvironmentObject var devRoots: DevRootsStore
    let onPrimaryAction: () -> Void
    let onRescan: () -> Void

    private var isNodeModulesScanner: Bool {
        entry.scanner.id == "node-modules-stale"
    }

    private var needsDevRootsConfig: Bool {
        isNodeModulesScanner && devRoots.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.top, 36)
                .padding(.horizontal, Theme.Spacing.xxxl)

            Spacer().frame(height: Theme.Spacing.xl)

            if needsDevRootsConfig {
                devRootsEmptyState
            } else if isNodeModulesScanner && !devRoots.isEmpty {
                nodeModulesContent
            } else if entry.items.isEmpty {
                emptyState
            } else {
                itemsList
            }
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(captionLabel)
                .fontStyle(Theme.Typography.caption)
                .foregroundStyle(Theme.Color.textSecondary)

            Spacer().frame(height: 10)

            heroNumber

            Spacer().frame(height: Theme.Spacing.xs)

            Text(entry.scanner.detail)
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textSecondary)

            Spacer().frame(height: Theme.Spacing.xl)

            HStack(spacing: Theme.Spacing.lg) {
                if !entry.items.isEmpty {
                    PrimaryButton(
                        title: "Limpar selecionados (\(formattedSelected))",
                        isDisabled: entry.selectedBytes == 0,
                        action: onPrimaryAction
                    )

                    Button(action: entry.toggleAll) {
                        Text(entry.selectionState == .all ? "Desmarcar todos" : "Selecionar todos")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Theme.Color.textPrimary)
                            .padding(.vertical, 11)
                            .padding(.horizontal, 20)
                    }
                    .buttonStyle(.plain)

                    ExportMenuButton(
                        entries: { [entry] },
                        isDisabled: entry.selectedBytes == 0
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var heroNumber: some View {
        let parts = formatBytesParts(entry.totalBytes)
        HStack(alignment: .lastTextBaseline, spacing: Theme.Spacing.sm) {
            Text(entry.scanner.name)
                .fontStyle(Theme.Typography.title)
                .foregroundStyle(Theme.Color.textPrimary)
            Spacer()
            Text(parts.number)
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(Theme.Color.textPrimary)
            Text(parts.unit)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.Color.textTertiary)
        }
    }

    // MARK: - List

    @ViewBuilder
    private var itemsList: some View {
        ScrollView {
            VStack(spacing: 2) {
                ForEach(entry.items) { item in
                    ItemRow(item: item, isOn: entry.binding(for: item))
                        .padding(.horizontal, Theme.Spacing.xxxl)
                }
            }
            .padding(.bottom, Theme.Spacing.xxl)
        }
    }

    // MARK: - Node modules special states

    @ViewBuilder
    private var nodeModulesContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            DevRootsManagedBar(devRoots: devRoots, onRescan: onRescan)
                .padding(.horizontal, Theme.Spacing.xxxl)
                .padding(.bottom, Theme.Spacing.lg)

            if entry.items.isEmpty {
                emptyState
            } else {
                itemsList
            }
        }
    }

    @ViewBuilder
    private var devRootsEmptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(Theme.Color.textTertiary)
            VStack(spacing: Theme.Spacing.xs) {
                Text("Nenhuma pasta de projetos configurada")
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                Text("Aponte para onde estão seus repositórios. Vemos vai procurar node_modules antigos só dentro dessas pastas.")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer().frame(height: Theme.Spacing.xs)
            PrimaryButton(title: "Adicionar pasta") {
                let added = devRoots.presentPicker()
                if !added.isEmpty {
                    onRescan()
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            switch entry.status {
            case .scanning:
                ProgressView()
                    .controlSize(.small)
                Text("Escaneando…")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            case .cleaning:
                ProgressView()
                    .controlSize(.small)
                Text("Limpando itens selecionados…")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            case .done:
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 24, weight: .regular))
                    .foregroundStyle(Theme.Color.textTertiary)
                Text("Categoria limpa.")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            case .ready:
                Text("Nenhum item recuperável encontrado.")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            case .idle:
                Text("Pronto para escanear.")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            case .error(let message):
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(Theme.Color.warning)
                Text(message)
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xxl)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var captionLabel: String {
        switch entry.status {
        case .scanning: return "Escaneando"
        case .cleaning: return "Limpando"
        case .done: return "Limpo"
        case .error: return "Erro"
        case .ready: return "Scan completo"
        case .idle: return "Pronto para escanear"
        }
    }

    private var formattedSelected: String {
        let parts = formatBytesParts(entry.selectedBytes)
        return "\(parts.number) \(parts.unit)"
    }
}

private struct DevRootsManagedBar: View {
    @ObservedObject var devRoots: DevRootsStore
    let onRescan: () -> Void

    @State private var showingManage = false

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "folder")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.Color.textTertiary)
            Text(summary)
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            Button("Gerenciar") { showingManage = true }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.Color.textPrimary)
                .underline()
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.md)
        .background(Theme.Color.bgSidebar)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
        .popover(isPresented: $showingManage, arrowEdge: .bottom) {
            DevRootsManagePopover(devRoots: devRoots, onChanged: onRescan)
        }
    }

    private var summary: String {
        let count = devRoots.roots.count
        if count == 1, let only = devRoots.roots.first {
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            return only.path.replacingOccurrences(of: home, with: "~")
        }
        return "\(count) pasta\(count == 1 ? "" : "s") configurada\(count == 1 ? "" : "s")"
    }
}

private struct DevRootsManagePopover: View {
    @ObservedObject var devRoots: DevRootsStore
    let onChanged: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Pastas de projetos")
                .fontStyle(Theme.Typography.caption)
                .foregroundStyle(Theme.Color.textSecondary)

            VStack(spacing: 2) {
                ForEach(devRoots.roots, id: \.self) { url in
                    HStack(spacing: Theme.Spacing.sm) {
                        Text(displayPath(url))
                            .fontStyle(Theme.Typography.body)
                            .foregroundStyle(Theme.Color.textPrimary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .help(url.path)
                        Spacer()
                        Button {
                            devRoots.remove(url)
                            onChanged()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Theme.Color.textTertiary)
                                .padding(4)
                        }
                        .buttonStyle(.plain)
                        .help("Remover")
                    }
                    .padding(.vertical, Theme.Spacing.xs)
                    .padding(.horizontal, Theme.Spacing.sm)
                }
            }

            Button {
                let added = devRoots.presentPicker()
                if !added.isEmpty {
                    onChanged()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Adicionar pasta")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(Theme.Color.textPrimary)
                .padding(.vertical, Theme.Spacing.sm)
                .padding(.horizontal, Theme.Spacing.md)
                .background(Theme.Color.track)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.Spacing.lg)
        .frame(width: 320)
    }

    private func displayPath(_ url: URL) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return url.path.replacingOccurrences(of: home, with: "~")
    }
}

struct ItemRow: View {
    let item: ScanItem
    @Binding var isOn: Bool

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.md) {
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.checkbox)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.label)
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(item.url?.path ?? item.label)
                if let note = item.note {
                    Text(note)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(Theme.Color.textTertiary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            Text(formatBytesParts(item.bytes).number + " " + formatBytesParts(item.bytes).unit)
                .fontStyle(Theme.Typography.bodyMedium)
                .foregroundStyle(Theme.Color.textSecondary)
                .monospacedDigit()
                .padding(.top, 1)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.md)
        .background(hovering ? Theme.Color.textPrimary.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
        .onHover { hovering = $0 }
        .contextMenu {
            if let url = item.url {
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                Button("Copy Path") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(url.path, forType: .string)
                }
            }
        }
    }
}
