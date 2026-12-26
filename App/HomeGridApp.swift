import SwiftUI

@main
struct HomeGridApp: App {
    @StateObject private var state = GridState(backend: DeviceGate.makeBackend())

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
        }
    }
}
