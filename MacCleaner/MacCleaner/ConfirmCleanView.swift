import SwiftUI

struct ConfirmCleanView: View {
    let entries: [ScannerEntry]
    let onConfirm: () -> Void
    let onCancel: () -> Void

    private var totalBytes: Int64 {
        entries.reduce(0) { $0 + $1.selectedBytes }
    }

    private var hasIrreversible: Bool {
        entries.contains { !$0.scanner.isReversible }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
            heading
            if hasIrreversible { irreversibleNotice }
            summaryList
            footer
        }
        .padding(Theme.Spacing.xl)
        .frame(width: 480)
        .background(Theme.Color.bgPrimary)
    }

    // MARK: - Heading

    @ViewBuilder
    private var heading: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("Limpar itens selecionados?")
                .fontStyle(Theme.Typography.title)
                .foregroundStyle(Theme.Color.textPrimary)

            HStack(alignment: .lastTextBaseline, spacing: Theme.Spacing.xs) {
                Text("Total a liberar")
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
                let parts = formatBytesParts(totalBytes)
                Text("\(parts.number) \(parts.unit)")
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Notice

    @ViewBuilder
    private var irreversibleNotice: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Color.warning)
            Text("Itens marcados como permanentes não podem ser recuperados. Itens da lixeira podem ser restaurados.")
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Color.warning.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
    }

    // MARK: - Summary list

    @ViewBuilder
    private var summaryList: some View {
        VStack(spacing: 0) {
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                SummaryRow(entry: entry)
                if index < entries.count - 1 {
                    Rectangle()
                        .fill(Theme.Color.border)
                        .frame(height: 0.5)
                }
            }
        }
        .background(Theme.Color.bgSidebar)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.panel))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.panel)
                .stroke(Theme.Color.border, lineWidth: 0.5)
        )
    }

    // MARK: - Footer

    @ViewBuilder
    private var footer: some View {
        HStack(spacing: Theme.Spacing.md) {
            ExportMenuButton(entries: { entries })
            Spacer()
            CancelButton(title: "Cancelar", action: onCancel)
                .keyboardShortcut(.cancelAction)
            PrimaryButton(title: "Limpar", action: onConfirm)
                .keyboardShortcut("c", modifiers: [.command, .shift])
        }
    }
}

private struct SummaryRow: View {
    let entry: ScannerEntry

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.scanner.name)
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                Text(detailText)
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(Theme.Color.textSecondary)
            }
            Spacer()
            badge
        }
        .padding(.vertical, Theme.Spacing.md)
        .padding(.horizontal, Theme.Spacing.lg)
    }

    private var detailText: String {
        let count = entry.selectedItems.count
        let suffix = count == 1 ? "item" : "itens"
        let parts = formatBytesParts(entry.selectedBytes)
        return "\(count) \(suffix) · \(parts.number) \(parts.unit)"
    }

    @ViewBuilder
    private var badge: some View {
        if entry.scanner.isReversible {
            Badge(
                title: "Lixeira",
                systemImage: "trash",
                tint: Theme.Color.textSecondary,
                background: Theme.Color.track
            )
        } else {
            Badge(
                title: "Permanente",
                systemImage: "exclamationmark.triangle.fill",
                tint: Theme.Color.warning,
                background: Theme.Color.warning.opacity(0.15)
            )
        }
    }
}

private struct Badge: View {
    let title: String
    let systemImage: String
    let tint: Color
    let background: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 9, weight: .semibold))
            Text(title)
                .fontStyle(Theme.Typography.caption)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, Theme.Spacing.sm)
        .padding(.vertical, 4)
        .background(background)
        .clipShape(Capsule())
    }
}

private struct CancelButton: View {
    let title: String
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Color.textPrimary)
                .padding(.vertical, 11)
                .padding(.horizontal, 20)
                .opacity(hovering ? 0.7 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
