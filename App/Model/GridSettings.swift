import Foundation

// Core, backend-agnostic model. No kernel, RemoteCall, or SwiftUI types here —
// this is the contract every HomeGrid module shares.

/// Home Screen and Dock capacity. `homeColumns` is the number of icon columns
/// on the Home Screen; `dockIcons` is the number of slots in the Dock. Stock on
/// this device is 4 and 4. The backend realises these on a live SpringBoard.
struct GridSettings: Equatable {
    /// Whether the override is active. When off, the backend applies stock.
    var isEnabled: Bool
    var homeColumns: Int
    var dockIcons: Int

    static let stock = GridSettings(isEnabled: false, homeColumns: 4, dockIcons: 4)

    /// Conservative ranges: just enough to add one of each, which is what the
    /// device layout tolerates. Wider grids raise the layout-break risk.
    static let homeColumnRange = 4...5
    static let dockIconRange = 4...5

    static func clampHomeColumns(_ value: Int) -> Int {
        min(max(value, homeColumnRange.lowerBound), homeColumnRange.upperBound)
    }

    static func clampDockIcons(_ value: Int) -> Int {
        min(max(value, dockIconRange.lowerBound), dockIconRange.upperBound)
    }

    /// The effective settings to apply: stock when disabled, otherwise clamped.
    var resolved: GridSettings {
        guard isEnabled else { return .stock }
        return GridSettings(
            isEnabled: true,
            homeColumns: GridSettings.clampHomeColumns(homeColumns),
            dockIcons: GridSettings.clampDockIcons(dockIcons)
        )
    }

    /// The Home grid differs from stock. On iOS 17+ the icon models are built
    /// with the grid at launch, so changing it resprings SpringBoard.
    var changesHomeGrid: Bool { resolved.homeColumns != GridSettings.stock.homeColumns }

    /// The Dock capacity differs from stock. The Dock model applies live.
    var changesDock: Bool { resolved.dockIcons != GridSettings.stock.dockIcons }

    /// Realising the change restarts SpringBoard (needed for the Home grid).
    var requiresRespring: Bool { changesHomeGrid }
}
