import XCTest
@testable import Trafio

final class FacadeAndMaskingTests: XCTestCase {
    override func tearDown() {
        Trafio.reset()
        super.tearDown()
    }

    func testDisabledSessionIsPassThrough() {
        let configuration = URLSessionConfiguration.ephemeral
        _ = Trafio.urlSession(enabled: false, configuration: configuration)

        XCTAssertNil(Trafio.runtimeOrNil)
        XCTAssertNil(Trafio.loggerRuntimeOrNil)
        XCTAssertFalse(
            (configuration.protocolClasses ?? []).contains { $0 == TrafioURLProtocol.self }
        )
    }

    func testEnabledSessionInstallsProtocol() {
        let configuration = URLSessionConfiguration.ephemeral
        let session = Trafio.urlSession(enabled: true, configuration: configuration)

        XCTAssertNotNil(Trafio.runtimeOrNil)
        XCTAssertNotNil(Trafio.loggerRuntimeOrNil)
        // The caller keeps ownership of its configuration object.
        XCTAssertFalse(
            (configuration.protocolClasses ?? []).contains { $0 == TrafioURLProtocol.self }
        )
        XCTAssertTrue(
            (session.configuration.protocolClasses ?? [])
                .contains { $0 == TrafioURLProtocol.self }
        )
    }

    func testInstallConfigurationAddsProtocolAndPreservesCallerConfig() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ExistingURLProtocol.self]
        configuration.timeoutIntervalForRequest = 42

        let decorated = Trafio.install(
            configuration,
            config: TrafioConfig(enabled: true)
        )

        XCTAssertNotNil(Trafio.runtimeOrNil)
        XCTAssertNotNil(Trafio.loggerRuntimeOrNil)

        // The caller's configuration stays untouched.
        XCTAssertEqual(configuration.protocolClasses?.count, 1)
        XCTAssertTrue(configuration.protocolClasses?.first == ExistingURLProtocol.self)

        // The decorated copy installs Trafio first and keeps existing protocols.
        let protocols = decorated.protocolClasses ?? []
        XCTAssertEqual(protocols.count, 2)
        XCTAssertTrue(protocols[0] == TrafioURLProtocol.self)
        XCTAssertTrue(protocols[1] == ExistingURLProtocol.self)
        XCTAssertEqual(decorated.timeoutIntervalForRequest, 42)

        // The runtime is bound, so the protocol handles absolute URLs.
        let request = URLRequest(url: URL(string: "https://api.example.com/v1/me")!)
        XCTAssertTrue(TrafioURLProtocol.canInit(with: request))
    }

    func testInstallDisabledReturnsConfigurationUnchanged() {
        let configuration = URLSessionConfiguration.ephemeral
        let returned = Trafio.install(configuration, enabled: false)

        XCTAssertNil(Trafio.runtimeOrNil)
        XCTAssertNil(Trafio.loggerRuntimeOrNil)
        XCTAssertTrue(returned === configuration)
        XCTAssertFalse(
            (returned.protocolClasses ?? []).contains { $0 == TrafioURLProtocol.self }
        )
    }

    func testDisabledSessionKeepsExistingInterception() {
        _ = Trafio.urlSession(enabled: true, configuration: .ephemeral)
        XCTAssertNotNil(Trafio.runtimeOrNil)
        XCTAssertNotNil(Trafio.loggerRuntimeOrNil)

        _ = Trafio.urlSession(enabled: false, configuration: .ephemeral)

        // A disabled config is a no-op for an enabled runtime: it neither
        // clears the log runtime nor unbinds interception.
        XCTAssertNotNil(Trafio.runtimeOrNil)
        XCTAssertNotNil(Trafio.loggerRuntimeOrNil)
    }

    func testEnabledSessionUsesConfig() {
        let config = TrafioConfig(
            host: "10.0.0.2",
            port: 7777,
            failOpen: false,
            device: DeviceMetadata(deviceName: "test-device"),
            enabled: true
        )
        _ = Trafio.makeSession(
            config: config,
            configuration: .ephemeral,
            probe: AlwaysReachableProbe()
        )

        XCTAssertEqual(Trafio.runtimeOrNil?.config.host ?? "", "10.0.0.2")
        XCTAssertEqual(Trafio.runtimeOrNil?.config.port ?? 0, 7777)
        XCTAssertFalse(Trafio.runtimeOrNil?.config.failOpen ?? true)
        XCTAssertEqual(Trafio.runtimeOrNil?.config.device?.deviceName ?? "", "test-device")
        XCTAssertEqual(Trafio.loggerRuntimeOrNil?.config.host ?? "", "10.0.0.2")
        Trafio.log("hi")
    }

    func testMaskingRedactsSecrets() {
        let headers = Masking.maskHeaders([
            "Authorization": "Bearer x",
            "Content-Type": "application/json",
        ])
        XCTAssertEqual(headers["Authorization"], "[REDACTED]")
        XCTAssertEqual(headers["Content-Type"], "application/json")

        let masked = Masking.maskJSONValue([
            "user": "a",
            "password": "p",
        ]) as! [String: Any]
        XCTAssertEqual(masked["user"] as? String, "a")
        XCTAssertEqual(masked["password"] as? String, "[REDACTED]")
    }

    func testMaskingCoversNewSecretKeys() {
        let headers = Masking.maskHeaders([
            "Set-Cookie": "sid=abc",
            "X-Auth-Token": "t",
            "Content-Type": "text/plain",
        ])
        XCTAssertEqual(headers["Set-Cookie"], "[REDACTED]")
        XCTAssertEqual(headers["X-Auth-Token"], "[REDACTED]")
        XCTAssertEqual(headers["Content-Type"], "text/plain")

        let masked = Masking.maskJSONValue([
            "session": "s",
            "session_id": "si",
            "id_token": "i",
            "client_secret": "c",
            "user": "a",
        ]) as! [String: Any]
        for key in ["session", "session_id", "id_token", "client_secret"] {
            XCTAssertEqual(masked[key] as? String, "[REDACTED]", key)
        }
        XCTAssertEqual(masked["user"] as? String, "a")
    }

    func testMaskJSONStringAcceptsAnyRoot() {
        let array = Masking.maskJSONString("[{\"token\":\"t\"},{\"user\":\"a\"}]")
        XCTAssertEqual(array, "[{\"token\":\"[REDACTED]\"},{\"user\":\"a\"}]")
        // Scalar roots are valid JSON too; unchanged output is fine, but the
        // call must not fall through as invalid.
        XCTAssertEqual(Masking.maskJSONString("\"plain\""), "\"plain\"")
        XCTAssertEqual(Masking.maskJSONString("not json"), "not json")
    }

    func testOfflineRoutingUsesOriginalSessionOnlyWhenFailOpen() async throws {
        for open in [false, true] {
            let config = URLSessionConfiguration.ephemeral
            config.protocolClasses = [AppProtocol.self]
            let session = Trafio.makeSession(
                config: TrafioConfig(failOpen: open, enabled: true),
                configuration: config, probe: NeverReachableProbe()
            )
            defer { session.invalidateAndCancel() }
            var request = URLRequest(url: URL(string: "https://127.0.0.1:1/test")!)
            request.httpMethod = "POST"
            request.httpBody = Data("original".utf8)
            request.timeoutInterval = 2
            do {
                let (data, _) = try await session.data(for: request)
                XCTAssertTrue(open)
                XCTAssertEqual(String(decoding: data, as: UTF8.self), "POST /test")
            } catch {
                XCTAssertFalse(open, "Original session did not handle fallback: \(error)")
                XCTAssertEqual((error as? URLError)?.code, .cannotConnectToHost)
            }
        }
    }

    func testDeclinedFallbackRedirectCompletesWithoutContactingOrigin() async throws {
        final class RejectRedirects: NSObject, URLSessionTaskDelegate {
            func urlSession(
                _ session: URLSession, task: URLSessionTask,
                willPerformHTTPRedirection response: HTTPURLResponse,
                newRequest request: URLRequest,
                completionHandler: @escaping (URLRequest?) -> Void
            ) {
                completionHandler(nil)
            }
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 3
        let session = Trafio.makeSession(
            config: TrafioConfig(enabled: true), configuration: config,
            probe: NeverReachableProbe(), delegate: RejectRedirects()
        )
        defer { session.invalidateAndCancel() }
        let url = URL(string: "https://127.0.0.1:1/test")!
        let (_, response) = try await session.data(from: url)
        XCTAssertEqual((response as? HTTPURLResponse)?.statusCode, 307)
        XCTAssertEqual(response.url, url)
    }

    func testRewriteHelper() {
        XCTAssertEqual(
            Trafio.rewrite("https://api.example.com/v1/me"),
            "http://127.0.0.1:6625/https://api.example.com/v1/me"
        )
    }
}

/// URLProtocol that never loads, used to prove existing protocol classes survive.
private final class ExistingURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { false }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {}
    override func stopLoading() {}
}

/// Only the app session has this protocol. The forwarding session strips it.
private final class AppProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let url = request.url, let client else { return }
        let response = URLResponse(url: url, mimeType: nil, expectedContentLength: -1, textEncodingName: nil)
        client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client.urlProtocol(self, didLoad: Data("\(request.httpMethod ?? "") \(url.path)".utf8))
        client.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
