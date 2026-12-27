import Foundation

/// Device backend. The scope is the iOS 27 range Terminus covers; the earlier
/// iOS 26 / DarkSword wave is out of scope and fails closed. The live-apply
/// path drives the RemoteCall engine (`demo/app/remotecall.m` in the Terminus
/// tree), which is NOT linked into this standalone build — so `canApply` is
/// `false` and `apply` throws until the engine is wired and the exact 24A446
/// icon-model classes are verified on hardware. See `docs/DEVICE.md`.
final class DeviceBackend: GridBackend {
    let machine: String
    let build: String
    let isTerminusEra: Bool
    let isProfiledTarget: Bool

    private(set) var hasAppliedThisBoot = false

    /// iOS 27 carries build major 24 (26.x is 23). Below that is the DarkSword
    /// wave and out of scope.
    private static let terminusBuildMajor = 24

    /// Builds the RemoteCall engine is profiled against for live apply.
    private static let profiledTargets: [(machine: String, build: String)] = [
        ("iPhone19,2", "24A446"),
        ("iPhone19,4", "24A94425"),
    ]

    init(machine: String, build: String) {
        self.machine = machine
        self.build = build
        self.isTerminusEra = (DeviceBackend.buildMajor(build) ?? 0) >= DeviceBackend.terminusBuildMajor
        self.isProfiledTarget = DeviceBackend.profiledTargets.contains {
            $0.machine == machine && $0.build == build
        }
    }

    private static func buildMajor(_ build: String) -> Int? {
        Int(build.prefix { $0.isNumber })
    }

    var name: String {
        isProfiledTarget ? "Terminus · \(machine)" : "Device"
    }

    // Live apply is gated until the engine is linked and the icon-model classes
    // are verified on hardware; see docs/DEVICE.md. The Home-grid relayout can
    // hang SpringBoard if it touches an unplaced model (iOS 27 walks a
    // 32767×32767 grid cell by cell), so this is never flipped on blind.
    let canApply = false

    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState {
        guard isTerminusEra else {
            return .unsupported("\(machine)/\(build) is outside the iOS 27 Terminus range.")
        }
        guard isProfiledTarget else {
            return .unsupported("\(machine)/\(build) has no verified apply profile.")
        }
        progress("Matched profiled Terminus target \(machine)/\(build).")
        progress("RemoteCall engine not linked in this build; live apply gated.")
        return .ready
    }

    func apply(_ settings: GridSettings) throws {
        // DEVICE TODO: drive the RemoteCall engine. Sequence in docs/DEVICE.md:
        //   Dock (live, lower risk): set the dock model's gridSize to dockIcons,
        //     then let the dock list view re-fit.
        //   Home grid (resprings): set the icon model gridSize to homeColumns on
        //     the already-placed root list models only — NEVER an unplaced model
        //     (it reports a 32767×32767 grid that iOS 27 walks cell by cell and
        //     hangs) — then respring. Stock root grid is not restored live on
        //     iOS 17+, so revert = respring/reboot.
        // Gated until linked and verified on hardware, so canApply stays false.
        // The grid-model ivar offsets for 24A446 must be recovered offline from
        // the dyld shared cache first — see docs/research/grid-payload.md.
        // Do NOT invent or call any kernel/RemoteCall API here.
        throw GridBackendError.unsupported(
            "Live apply isn't wired in this build. See docs/DEVICE.md."
        )
    }
}
