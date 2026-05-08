import SwiftUI

struct OverviewView: View {
    @ObservedObject var viewModel: ScannerListViewModel
    let onPrimaryAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxl) {
                heroSection
                if shouldShowCategories {
                    categoriesSection
                }
            }
            .padding(.vertical, 36)
            .padding(.horizontal, Theme.Spacing.xxxl)
        }
    }

    // MARK: - Hero

    @ViewBuilder
    private var heroSection: some View {
        switch viewModel.overviewState {
        case .idle:
            idleHero
        case .scanning(let completed, let total):
            scanningHero(completed: completed, total: total)
        case .results:
            resultsHero
        }
    }

    // MARK: idle

    @ViewBuilder
    private var idleHero: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Pronto para escanear")
                .fontStyle(Theme.Typography.caption)
                .foregroundStyle(Theme.Color.textSecondary)

            Spacer().frame(height: 10)

            Text("Vamos descobrir o que pode ser limpo.")
                .font(.system(size: 32, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(Theme.Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: Theme.Spacing.xs)

            Text("Caches do Xcode, node_modules órfãos, Docker, Homebrew e mais — em uma passada.")
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: Theme.Spacing.xl)

            PrimaryButton(title: "Iniciar escaneamento") {
                Task { await viewModel.scanAll() }
            }
        }
    }

    // MARK: scanning

    @ViewBuilder
    private func scanningHero(completed: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Theme.Spacing.sm) {
                Text("Escaneando \(completed) de \(total)")
                    .fontStyle(Theme.Typography.caption)
                    .foregroundStyle(Theme.Color.textSecondary)
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.7)
                    .frame(width: 14, height: 14)
            }

            Spacer().frame(height: 10)

            heroNumber(bytes: viewModel.totalFoundBytes, primary: false)

            Spacer().frame(height: Theme.Spacing.md)

            ProgressBar(
                progress: total > 0 ? Double(completed) / Double(total) : 0,
                indeterminate: completed == 0
            )
            .frame(maxWidth: 320)

            Spacer().frame(height: Theme.Spacing.xs)

            Text("Procurando arquivos recuperáveis…")
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textSecondary)
        }
    }

    // MARK: results

    @ViewBuilder
    private var resultsHero: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(resultsCaption)
                .fontStyle(Theme.Typography.caption)
                .foregroundStyle(Theme.Color.textSecondary)

            Spacer().frame(height: 10)

            heroNumber(bytes: viewModel.totalFoundBytes, primary: true)

            Spacer().frame(height: Theme.Spacing.xs)

            Text(resultsSubtitle)
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textSecondary)

            if let summary = viewModel.cleanSummary {
                Spacer().frame(height: Theme.Spacing.lg)
                CleanSummaryBanner(summary: summary)
            }

            Spacer().frame(height: Theme.Spacing.xl)

            resultsActions
        }
    }

    @ViewBuilder
    private func heroNumber(bytes: Int64, primary: Bool) -> some View {
        let parts = formatBytesParts(bytes)
        HStack(alignment: .lastTextBaseline, spacing: Theme.Spacing.sm) {
            Text(parts.number)
                .fontStyle(Theme.Typography.display)
                .foregroundStyle(primary ? Theme.Color.textPrimary : Theme.Color.textTertiary)
            Text(parts.unit)
                .fontStyle(Theme.Typography.displayUnit)
                .foregroundStyle(Theme.Color.textTertiary)
        }
    }

    @ViewBuilder
    private var resultsActions: some View {
        HStack(spacing: Theme.Spacing.lg) {
            if viewModel.hasScanResults {
                PrimaryButton(
                    title: "Limpar tudo (\(formattedSelected))",
                    isDisabled: !viewModel.hasSelection,
                    action: onPrimaryAction
                )
                SecondaryButton(
                    title: viewModel.isScanning ? "Escaneando…" : "Escanear novamente",
                    isDisabled: viewModel.isScanning
                ) {
                    Task { await viewModel.scanAll() }
                }
                ExportMenuButton(
                    entries: { viewModel.scanners },
                    isDisabled: !viewModel.hasSelection
                )
            } else {
                SecondaryButton(
                    title: "Escanear novamente",
                    isDisabled: viewModel.isScanning
                ) {
                    Task { await viewModel.scanAll() }
                }
            }
        }
    }

    // MARK: - Categories

    @ViewBuilder
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Categorias")
                .fontStyle(Theme.Typography.caption)
                .foregroundStyle(Theme.Color.textSecondary)
                .padding(.horizontal, Theme.Spacing.md)

            VStack(spacing: 2) {
                ForEach(viewModel.scanners) { entry in
                    CategoryBar(
                        label: entry.scanner.name,
                        bytes: entry.totalBytes,
                        maxBytes: viewModel.maxBytesPerScanner
                    ) {
                        viewModel.sidebarSelection = .scanner(entry.id)
                    }
                }
            }
        }
    }

    // MARK: - Computed

    private var shouldShowCategories: Bool {
        switch viewModel.overviewState {
        case .results: return viewModel.hasScanResults
        default: return false
        }
    }

    private var resultsCaption: String {
        if viewModel.hasScanResults { return "Scan completo" }
        return "Tudo limpo"
    }

    private var resultsSubtitle: String {
        if viewModel.hasScanResults {
            let count = viewModel.scanners.filter { $0.totalBytes > 0 }.count
            return "recuperáveis em \(count) categoria\(count == 1 ? "" : "s")"
        }
        return "Você está em dia. Volte quando precisar liberar mais espaço."
    }

    private var formattedSelected: String {
        let parts = formatBytesParts(viewModel.totalSelectedBytes)
        return "\(parts.number) \(parts.unit)"
    }
}

// MARK: - Components

struct PrimaryButton: View {
    let title: String
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var hovering = false
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Color.accentForeground)
                .padding(.vertical, 11)
                .padding(.horizontal, 24)
                .background(Theme.Color.accent.opacity(hovering ? 0.9 : 1))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.button))
                .opacity(isDisabled ? 0.4 : 1)
                .scaleEffect(pressed ? 0.98 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { hovering = $0 }
        .pressEvents(onPress: { pressed = true }, onRelease: { pressed = false })
    }
}

struct SecondaryButton: View {
    let title: String
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                Image(systemName: "arrow.right")
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(Theme.Color.textPrimary)
            .padding(.vertical, 11)
            .padding(.horizontal, 20)
            .opacity(isDisabled ? 0.4 : (hovering ? 0.7 : 1))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .onHover { hovering = $0 }
    }
}

struct ProgressBar: View {
    let progress: Double
    var indeterminate: Bool = false

    @State private var indeterminatePhase: CGFloat = -0.3

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.Color.track)
                    .frame(height: 4)
                if indeterminate {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.Color.textPrimary)
                        .frame(width: geo.size.width * 0.3, height: 4)
                        .offset(x: geo.size.width * indeterminatePhase)
                        .onAppear {
                            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                                indeterminatePhase = 1.0
                            }
                        }
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.Color.textPrimary)
                        .frame(width: max(0, geo.size.width * progress), height: 4)
                        .animation(.easeOut(duration: 0.3), value: progress)
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)
            .clipShape(RoundedRectangle(cornerRadius: 2))
        }
        .frame(height: 4)
    }
}

private struct CleanSummaryBanner: View {
    let summary: CleanSummary

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Color.textPrimary)
            let parts = formatBytesParts(summary.bytes)
            Text("Liberou \(parts.number) \(parts.unit) em \(summary.categories) categoria\(summary.categories == 1 ? "" : "s").")
                .fontStyle(Theme.Typography.body)
                .foregroundStyle(Theme.Color.textPrimary)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Color.track)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
    }
}

private struct PressEventsModifier: ViewModifier {
    let onPress: () -> Void
    let onRelease: () -> Void

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in onPress() }
                .onEnded { _ in onRelease() }
        )
    }
}

extension View {
    func pressEvents(onPress: @escaping () -> Void, onRelease: @escaping () -> Void) -> some View {
        modifier(PressEventsModifier(onPress: onPress, onRelease: onRelease))
    }
}
