import Foundation

struct IOSSimulatorScanner: Scanner {
    let id = "ios-simulators-unavailable"
    let name = "Simulators indisponíveis"
    let detail = "Simulators de runtimes iOS/watchOS/tvOS removidos que ainda ocupam espaço em disco."
    var isReversible: Bool { false }

    func scan() async throws -> ScanResult {
        let output = try await runCommand("/usr/bin/xcrun", args: ["simctl", "list", "devices", "--json"])
        guard let data = output.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let devices = json["devices"] as? [String: [[String: Any]]]
        else { return .empty }

        let home = FileManager.default.homeDirectoryForCurrentUser
        let devicesDir = home.appendingPathComponent("Library/Developer/CoreSimulator/Devices")

        var items: [ScanItem] = []
        for (runtime, deviceList) in devices {
            for device in deviceList {
                let isAvailable = device["isAvailable"] as? Bool ?? true
                guard !isAvailable else { continue }
                guard let udid = device["udid"] as? String,
                      let name = device["name"] as? String
                else { continue }

                let folder = devicesDir.appendingPathComponent(udid)
                let bytes = await directorySize(folder)
                let runtimeShort = runtime
                    .replacingOccurrences(of: "com.apple.CoreSimulator.SimRuntime.", with: "")
                    .replacingOccurrences(of: "-", with: " ")
                let unavailReason = (device["availabilityError"] as? String) ?? "runtime indisponível"
                let label = "\(name) · \(runtimeShort)"
                items.append(ScanItem(
                    url: folder,
                    label: label,
                    bytes: bytes,
                    note: "Motivo: \(unavailReason)"
                ))
            }
        }
        return ScanResult(items: items.sorted { $0.bytes > $1.bytes })
    }

    func clean(_ items: [ScanItem]) async throws {
        for item in items {
            guard let url = item.url else { continue }
            let udid = url.lastPathComponent
            _ = try await runCommand("/usr/bin/xcrun", args: ["simctl", "delete", udid])
        }
    }
}
