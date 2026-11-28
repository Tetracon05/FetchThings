#if DIRECT_DISTRIBUTION
import Combine
import Observation
import Sparkle
import SwiftUI

/// Updates for the copy downloaded from GitHub (the `FetchThingsDirect` target), through Sparkle. The App Store copy is
/// built without it: the App Store updates that one, and App Review does not accept an app that updates itself.
///
/// The feed is `SUFeedURL` in `App/Info-Direct.plist`: the `appcast.xml` attached to the latest GitHub release, which
/// the release workflow writes and signs with the EdDSA key whose public half is `SUPublicEDKey`. Under the App Sandbox
/// Sparkle installs through its Installer Launcher service (`SUEnableInstallerLauncherService`), which the direct
/// target's entitlements let the app reach.
@MainActor
@Observable
final class Updater {
    static let shared = Updater()

    /// Whether "Check for Updates…" can run now (not while a check is already in progress).
    private(set) var canCheckForUpdates = false

    @ObservationIgnored private let controller: SPUStandardUpdaterController
    @ObservationIgnored private var observation: AnyCancellable?

    private init() {
        // Started at once: Sparkle schedules its own background checks, and asks the user on the second launch whether
        // it may check automatically.
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        observation = controller.updater.publisher(for: \.canCheckForUpdates)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.canCheckForUpdates = value }
    }

    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }

    /// Whether Sparkle looks for updates by itself (once a day).
    var checksAutomatically: Bool {
        get {
            access(keyPath: \.checksAutomatically)
            return controller.updater.automaticallyChecksForUpdates
        }
        set {
            withMutation(keyPath: \.checksAutomatically) {
                controller.updater.automaticallyChecksForUpdates = newValue
            }
        }
    }
}

/// "Check for Updates…" in the app menu, below "About FetchThings", where Mac apps put it.
struct UpdateCommands: Commands {
    let updater: Updater

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") { updater.checkForUpdates() }
                .disabled(!updater.canCheckForUpdates)
        }
    }
}

/// The Updates section of Settings > General.
struct UpdateSettings: View {
    @Bindable var updater: Updater

    var body: some View {
        TileSection(title: Text("Updates")) {
            SettingTile(
                symbol: "arrow.triangle.2.circlepath", tint: .blue, title: Text("Check for updates automatically"),
                detail: Text("New versions are downloaded from GitHub and installed when you agree.")
            ) {
                Toggle("Check for updates automatically", isOn: $updater.checksAutomatically)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }
}
#endif
