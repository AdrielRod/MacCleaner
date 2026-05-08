import SwiftUI

struct SidebarView: View {
    @ObservedObject var viewModel: ScannerListViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: Theme.Spacing.xxl + Theme.Spacing.lg)

            VStack(alignment: .leading, spacing: 2) {
                SidebarItem(
                    label: "Visão geral",
                    isSelected: viewModel.sidebarSelection == .overview
                ) {
                    viewModel.sidebarSelection = .overview
                }

                Spacer().frame(height: Theme.Spacing.md)

                Text("Categorias")
                    .fontStyle(Theme.Typography.caption)
                    .foregroundStyle(Theme.Color.textTertiary)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.bottom, Theme.Spacing.xs)

                ForEach(viewModel.scanners) { entry in
                    SidebarScannerItem(
                        entry: entry,
                        isSelected: viewModel.sidebarSelection == .scanner(entry.id)
                    ) {
                        viewModel.sidebarSelection = .scanner(entry.id)
                    }
                }
            }
            .padding(.horizontal, 14)

            Spacer()
        }
        .frame(width: 200)
        .background(Theme.Color.bgSidebar)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Theme.Color.border)
                .frame(width: 0.5)
        }
    }
}

private struct SidebarItem: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(isSelected ? Theme.Color.accentForeground : Theme.Color.textPrimary)
                Spacer()
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 9)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    @ViewBuilder
    private var background: some View {
        if isSelected {
            Theme.Color.accent
        } else if hovering {
            Theme.Color.textPrimary.opacity(0.04)
        } else {
            Color.clear
        }
    }
}

private struct SidebarScannerItem: View {
    @ObservedObject var entry: ScannerEntry
    let isSelected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack {
                Text(entry.scanner.name)
                    .fontStyle(Theme.Typography.body)
                    .foregroundStyle(isSelected ? Theme.Color.accentForeground : Theme.Color.textPrimary)
                    .lineLimit(1)
                Spacer()
                if entry.totalBytes > 0 {
                    Text(formatBytesParts(entry.totalBytes).number + " " + formatBytesParts(entry.totalBytes).unit)
                        .fontStyle(Theme.Typography.body)
                        .foregroundStyle(isSelected ? Theme.Color.accentForeground.opacity(0.8) : Theme.Color.textTertiary)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 9)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    @ViewBuilder
    private var background: some View {
        if isSelected {
            Theme.Color.accent
        } else if hovering {
            Theme.Color.textPrimary.opacity(0.04)
        } else {
            Color.clear
        }
    }
}
