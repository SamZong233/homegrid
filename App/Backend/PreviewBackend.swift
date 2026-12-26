import Foundation

/// Simulator backend. No exploit, no SpringBoard — it models the device
/// contract (staged preparation, one apply per boot) in memory so the whole UI
/// builds, runs, and is screenshot-testable. A fresh instance per launch stands
/// in for a reboot.
final class PreviewBackend: GridBackend {
    let name = "Preview"
    let canApply = true

    private(set) var hasAppliedThisBoot = false
    private(set) var lastApplied: GridSettings = .stock

    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState {
        let stages = [
            "Resolving KASLR slide…",
            "Kernel read/write up.",
            "Located SpringBoard.",
        ]
        for stage in stages {
            progress(stage)
            try? await Task.sleep(nanoseconds: 180_000_000)
        }
        return .ready
    }

    func apply(_ settings: GridSettings) throws {
        guard !hasAppliedThisBoot else { throw GridBackendError.alreadyAppliedThisBoot }
        lastApplied = settings.resolved
        hasAppliedThisBoot = true
    }
}
