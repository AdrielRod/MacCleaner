import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ScannerListViewModel()
    @State private var showingConfirmation = false

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(viewModel: viewModel)
            mainContent
        }
        .frame(minWidth: 880, minHeight: 560)
        .background(Theme.Color.bgPrimary)
        .overlay(alignment: .topTrailing) { wordmark }
        .sheet(isPresented: $showingConfirmation) {
            ConfirmCleanView(
                entries: viewModel.scanners.filter { $0.selectedBytes > 0 },
                onConfirm: {
                    showingConfirmation = false
                    Task { await viewModel.cleanSelected() }
                },
                onCancel: { showingConfirmation = false }
            )
        }
    }

    @ViewBuilder
    private var mainContent: some View {
        Group {
            switch viewModel.sidebarSelection {
            case .overview:
                OverviewView(
                    viewModel: viewModel,
                    onPrimaryAction: { showingConfirmation = true }
                )
            case .scanner(let id):
                if let entry = viewModel.entry(for: id) {
                    CategoryDetailView(
                        entry: entry,
                        onPrimaryAction: { showingConfirmation = true },
                        onRescan: {
                            Task { await viewModel.rescan(id) }
                        }
                    )
                } else {
                    EmptyView()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var wordmark: some View {
        Text("Vemos · Cleaner")
            .fontStyle(Theme.Typography.caption)
            .foregroundStyle(Theme.Color.textSecondary)
            .padding(.trailing, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.md)
    }
}

#Preview {
    ContentView()
}
