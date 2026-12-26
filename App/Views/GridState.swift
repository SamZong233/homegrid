import SwiftUI

/// Observable store between the SwiftUI views and a `GridBackend`. Owns the
/// editable settings, the access state, and the one-apply-per-boot mirror. The
/// views never touch a backend directly; they go through here.
@MainActor
final class GridState: ObservableObject {
    private let backend: GridBackend

    @Published var settings: GridSettings = .stock
    @Published var access: AccessState
    @Published var errorMessage: String?
    @Published private(set) var appliedThisBoot: Bool

    init(backend: GridBackend) {
        self.backend = backend
        // Always start idle: applying needs the engine prepared first (KASLR,
        // KRW, SpringBoard takeover). A capable backend offers Prepare Access;
        // a gated one simply stays idle with no button.
        self.access = .idle
        self.appliedThisBoot = backend.hasAppliedThisBoot
    }

    var canApply: Bool { backend.canApply }
    var backendName: String { backend.name }

    private var prepareToken = 0
    private var preparing = false

    /// Run the backend's access preparation, reflecting each progress line as it
    /// arrives. Each run holds a token and an in-flight flag so a late progress
    /// line can't revert the settled final state.
    func prepareAccess() async {
        prepareToken &+= 1
        let token = prepareToken
        preparing = true
        let result = await backend.prepareAccess { [weak self] line in
            Task { @MainActor in
                guard let self, token == self.prepareToken, self.preparing else { return }
                self.access = .preparing(line)
            }
        }
        guard token == prepareToken else { return }
        preparing = false
        access = result
    }

    /// Apply the current settings live. Refuses unless access is ready; never
    /// claims applied when the backend threw.
    func apply() {
        guard access.isReady else {
            errorMessage = GridBackendError.notReady.localizedDescription
            return
        }
        do {
            try backend.apply(settings)
            appliedThisBoot = backend.hasAppliedThisBoot
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Drives the Apply button: ready, and not already spent this boot.
    var canApplyNow: Bool {
        canApply && access.isReady && !appliedThisBoot
    }
}
