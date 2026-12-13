import Foundation
import Trafio

/// Debug-only URLSession for the sample.
enum TrafioBootstrap {
    static let session: URLSession = Trafio.urlSession(
        config: TrafioConfig(
            enabled: true,
            device: DeviceMetadata(
                deviceId: "swift-sample-1",
                deviceName: "swift-sample",
                os: "macos",
                appVersion: "0.1.0"
            )
        )
    )
}

@main
struct TrafioSwiftSampleApp {
    static func main() async {
        _ = TrafioBootstrap.session
        print("Trafio session ready — Desktop should be Listening :6625")
        print("Running \(DemoScenarios.all.count) scenarios …\n")

        var failed = 0
        for scenario in DemoScenarios.all {
            let result = await DemoRunner.run(scenario)
            let status = result.status.map(String.init) ?? "—"
            print("[\(result.id)] \(result.ok ? "OK" : "FAIL") status=\(status) \(result.detail.prefix(120))")
            if !result.ok { failed += 1 }
            try? await Task.sleep(nanoseconds: 300_000_000)
        }

        if failed > 0 {
            fputs("FAILED \(failed) scenario(s)\n", stderr)
            exit(1)
        }
        print("\n=== All scenarios complete ===")
    }
}
