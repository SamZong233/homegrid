import SwiftUI

/// The single screen: an access/status banner, a live layout preview, the grid
/// controls, and the live-apply action. Every control binds through `GridState`.
struct RootView: View {
    @EnvironmentObject private var state: GridState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    accessBanner
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                enableSection
                previewSection
                controlsSection
                applySection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("HomeGrid")
            .alert("Something went wrong", isPresented: errorAlertBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(state.errorMessage ?? "")
            }
        }
    }

    // MARK: - Enable

    @ViewBuilder
    private var enableSection: some View {
        Section {
            Toggle("Enable", isOn: $state.settings.isEnabled)
        } footer: {
            if !state.settings.isEnabled {
                Text("Stock layout is applied while this is off.")
            }
        }
    }

    // MARK: - Layout preview

    private var previewSection: some View {
        Section("Preview") {
            layoutPreview
                .opacity(state.settings.isEnabled ? 1 : 0.4)
        }
    }

    @ViewBuilder
    private var layoutPreview: some View {
        let resolved = state.settings.resolved
        VStack(spacing: 20) {
            homeGrid(columns: resolved.homeColumns)
            dock(icons: resolved.dockIcons)
        }
        .padding(.vertical, 8)
    }

    private func homeGrid(columns: Int) -> some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns),
            spacing: 8
        ) {
            ForEach(0..<(columns * 2), id: \.self) { _ in
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary)
                    .aspectRatio(1, contentMode: .fit)
            }
        }
    }

    private func dock(icons: Int) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<icons, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 16))
    }

    // MARK: - Grid controls

    @ViewBuilder
    private var controlsSection: some View {
        Section {
            Stepper(value: $state.settings.homeColumns, in: GridSettings.homeColumnRange) {
                Text("Home Screen columns: \(state.settings.homeColumns)")
            }
            .disabled(!state.settings.isEnabled)

            Stepper(value: $state.settings.dockIcons, in: GridSettings.dockIconRange) {
                Text("Dock icons: \(state.settings.dockIcons)")
            }
            .disabled(!state.settings.isEnabled)
        } footer: {
            if state.settings.requiresRespring {
                Text("Changing Home Screen columns resprings SpringBoard. The Dock change applies live.")
            }
        }
    }

    // MARK: - Apply

    @ViewBuilder
    private var applySection: some View {
        Section {
            if state.appliedThisBoot {
                Text("Applied. Reboot before applying again.")
                    .foregroundStyle(.secondary)
            } else {
                Button("Apply") { state.apply() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!state.canApplyNow)
            }
        } footer: {
            if state.canApply && !state.appliedThisBoot {
                Text("Applies live via SpringBoard. One apply per boot; reboot to revert.")
            }
        }
    }

    // MARK: - Access banner

    @ViewBuilder
    private var accessBanner: some View {
        GlassEffectContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: bannerSymbol)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.backendName)
                            .font(.headline)
                        Text(accessDescription)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }

                if !state.canApply {
                    Text("Live apply isn't wired in this build. See docs/DEVICE.md.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                switch state.access {
                case .idle, .failed:
                    if state.canApply {
                        Button("Prepare Access") {
                            Task { await state.prepareAccess() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                case .preparing:
                    ProgressView()
                        .controlSize(.small)
                case .ready, .unsupported:
                    EmptyView()
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    private var bannerSymbol: String {
        switch state.access {
        case .idle: return "lock"
        case .preparing: return "hourglass"
        case .ready: return "checkmark.seal"
        case .unsupported: return "exclamationmark.triangle"
        case .failed: return "xmark.octagon"
        }
    }

    private var accessDescription: String {
        switch state.access {
        case .idle: return state.canApply ? "Access not prepared." : "Live apply unavailable."
        case .preparing(let line): return line
        case .ready: return state.canApply ? "Ready to apply." : "Live apply unavailable."
        case .unsupported(let reason): return reason
        case .failed(let reason): return reason
        }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { state.errorMessage != nil },
            set: { presented in if !presented { state.errorMessage = nil } }
        )
    }
}
