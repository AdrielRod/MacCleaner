import Foundation
import SwiftUI
import Combine

@MainActor
final class ScannerEntry: ObservableObject, Identifiable {
    enum Status: Equatable {
        case idle
        case scanning
        case ready
        case cleaning
        case done
        case error(String)
    }

    enum SelectionState {
        case none
        case partial
        case all
    }

    nonisolated let scanner: any Scanner
    @Published var status: Status = .idle
    @Published var result: ScanResult?
    @Published var selectedItemIDs: Set<UUID> = []
    @Published var isExpanded: Bool = false

    nonisolated var id: String { scanner.id }

    init(scanner: any Scanner) { self.scanner = scanner }

    var items: [ScanItem] { result?.items ?? [] }

    var selectedItems: [ScanItem] {
        items.filter { selectedItemIDs.contains($0.id) }
    }

    var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.bytes }
    }

    var totalBytes: Int64 { result?.totalBytes ?? 0 }

    var selectionState: SelectionState {
        guard !items.isEmpty else { return .none }
        let count = items.filter { selectedItemIDs.contains($0.id) }.count
        if count == 0 { return .none }
        if count == items.count { return .all }
        return .partial
    }

    func toggleAll() {
        if selectionState == .all {
            selectedItemIDs.removeAll()
        } else {
            selectedItemIDs = Set(items.map { $0.id })
        }
    }

    func selectAllItems() {
        selectedItemIDs = Set(items.map { $0.id })
    }

    func binding(for item: ScanItem) -> Binding<Bool> {
        Binding(
            get: { self.selectedItemIDs.contains(item.id) },
            set: { newValue in
                if newValue {
                    self.selectedItemIDs.insert(item.id)
                } else {
                    self.selectedItemIDs.remove(item.id)
                }
            }
        )
    }
}

enum SidebarSelection: Hashable {
    case overview
    case scanner(String)
}

enum OverviewState: Equatable {
    case idle
    case scanning(completed: Int, total: Int)
    case results
}

struct CleanSummary: Equatable {
    let bytes: Int64
    let categories: Int
}

@MainActor
final class ScannerListViewModel: ObservableObject {
    @Published var scanners: [ScannerEntry] = [
        ScannerEntry(scanner: XcodeDerivedDataScanner()),
        ScannerEntry(scanner: XcodeDeviceSupportScanner()),
        ScannerEntry(scanner: IOSSimulatorScanner()),
        ScannerEntry(scanner: NodeModulesScanner()),
        ScannerEntry(scanner: DockerScanner()),
        ScannerEntry(scanner: HomebrewScanner()),
        ScannerEntry(scanner: UserCachesScanner()),
        ScannerEntry(scanner: LogsScanner()),
    ]
    @Published var sidebarSelection: SidebarSelection = .overview
    @Published var cleanSummary: CleanSummary?

    private var cancellables: Set<AnyCancellable> = []

    init() {
        for entry in scanners {
            entry.objectWillChange
                .sink { [weak self] in self?.objectWillChange.send() }
                .store(in: &cancellables)
        }
    }

    var hasScanResults: Bool { totalFoundBytes > 0 }

    var overviewState: OverviewState {
        if isScanning {
            let total = scanners.count
            let completed = scanners.filter { entry in
                switch entry.status {
                case .ready, .done, .error: return true
                default: return false
                }
            }.count
            return .scanning(completed: completed, total: total)
        }
        if scanners.contains(where: { $0.result != nil }) {
            return .results
        }
        return .idle
    }

    var maxBytesPerScanner: Int64 {
        scanners.map { $0.totalBytes }.max() ?? 0
    }

    func entry(for id: String) -> ScannerEntry? {
        scanners.first { $0.id == id }
    }

    var isScanning: Bool { scanners.contains { $0.status == .scanning } }

    var hasSelection: Bool { scanners.contains { $0.selectedBytes > 0 } }

    var totalFoundBytes: Int64 {
        scanners.reduce(0) { $0 + $1.totalBytes }
    }

    var totalSelectedBytes: Int64 {
        scanners.reduce(0) { $0 + $1.selectedBytes }
    }

    var summaryLine: String {
        if isScanning { return "Scanning…" }
        if totalFoundBytes > 0 {
            return "Found \(formatBytes(totalFoundBytes)) — \(formatBytes(totalSelectedBytes)) selected"
        }
        return "Click Scan to start"
    }

    func scanAll() async {
        cleanSummary = nil
        await withTaskGroup(of: Void.self) { group in
            for entry in scanners {
                group.addTask { @MainActor [entry] in
                    await self.scan(entry)
                }
            }
        }
    }

    func rescan(_ entryID: String) async {
        guard let entry = entry(for: entryID) else { return }
        await scan(entry)
    }

    private func scan(_ entry: ScannerEntry) async {
        entry.status = .scanning
        entry.result = nil
        entry.selectedItemIDs = []
        do {
            let result = try await entry.scanner.scan()
            entry.result = result
            entry.selectAllItems()
            entry.status = .ready
        } catch {
            entry.status = .error(error.localizedDescription)
        }
    }

    func cleanSelected() async {
        var freedBytes: Int64 = 0
        var categoriesTouched = 0
        for entry in scanners {
            let toClean = entry.selectedItems
            guard !toClean.isEmpty else { continue }
            let bytesAttempt = entry.selectedBytes
            entry.status = .cleaning
            do {
                try await entry.scanner.clean(toClean)
                let cleanedIDs = Set(toClean.map { $0.id })
                entry.selectedItemIDs.subtract(cleanedIDs)
                if let result = entry.result {
                    let remaining = result.items.filter { !cleanedIDs.contains($0.id) }
                    entry.result = ScanResult(items: remaining)
                    entry.status = remaining.isEmpty ? .done : .ready
                } else {
                    entry.status = .done
                }
                freedBytes += bytesAttempt
                categoriesTouched += 1
            } catch {
                entry.status = .error(error.localizedDescription)
            }
        }
        if categoriesTouched > 0 {
            cleanSummary = CleanSummary(bytes: freedBytes, categories: categoriesTouched)
        }
    }
}

func formatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
