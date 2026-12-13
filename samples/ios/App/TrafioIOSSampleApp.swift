import Foundation
import SwiftUI
import Trafio

/// Debug-only URLSession for the sample.
///
/// A real app creates the same kind of session in its own networking layer.
enum TrafioBootstrap {
    #if DEBUG
    static let isEnabled = true
    #else
    static let isEnabled = false
    #endif

    // Longer probe timeout for the physical-device USB tunnel; failOpen keeps
    // requests on the real host while the bridge reconnects.
    static let session: URLSession = Trafio.urlSession(
        config: TrafioConfig(enabled: isEnabled, probeTimeoutMs: 4000)
    )
}

@main
struct TrafioIOSSampleApp: App {
    init() {
        // Create the session once so the USB bridge and logging are ready.
        _ = TrafioBootstrap.session
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
