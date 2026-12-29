import Network
import WebKit
import XCTest

final class SecurityTests: XCTestCase {
    private static let csp = "<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'\">"

    /// A document must not be able to contact a server just by being previewed.
    @MainActor
    func testDocumentCannotPreconnect() async throws {
        let connected = expectation(description: "control connects")
        connected.assertForOverFulfill = false
        nonisolated(unsafe) var connections = 0
        let ready = expectation(description: "listening")
        let listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { connection in
            connections += 1
            connection.cancel()
            connected.fulfill()
        }
        listener.stateUpdateHandler = { if case .ready = $0 { ready.fulfill() } }
        listener.start(queue: .main)
        defer { listener.cancel() }
        await fulfillment(of: [ready], timeout: 5)
        let link = "<link rel=\"preconnect\" href=\"http://127.0.0.1:\(listener.port!.rawValue)\">"

        let webView = MarkdownWebView()
        let loaded = expectation(description: "loaded")
        webView.onLoad = { loaded.fulfill() }
        webView.show("# Hi\n\n\(link)\n\ntext \(link)", file: URL(fileURLWithPath: "/tmp/a.md"), allowRemoteImages: false)
        await fulfillment(of: [loaded], timeout: 15)
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(connections, 0)

        // Control: the same tag does connect in spite of the CSP when it is not neutralized.
        let control = WKWebView()
        control.loadHTMLString(Self.csp + link, baseURL: URL(string: "http://127.0.0.1/"))
        await fulfillment(of: [connected], timeout: 10)
    }

    func testHeadTagsAreEscaped() {
        for tag in ["<link rel=x>", "<LINK\nrel=x>", "<meta charset=x>", "<base/href=x>"] {
            for source in [tag, "text \(tag)", "<div>\(tag)</div>"] {
                let html = MarkdownRenderer.htmlBody(source)
                XCTAssertNil(html.range(of: "<(link|meta|base)", options: [.regularExpression, .caseInsensitive]), html)
            }
        }
        XCTAssert(MarkdownRenderer.htmlBody("<p align=\"center\"><img src=\"a.png\"></p>").contains("<img src=\"a.png\">"))
    }

    func testSymlinkToAppIsNotMarkdown() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let real = folder.appendingPathComponent("real.md")
        try "# Hi".write(to: real, atomically: true, encoding: .utf8)
        let good = folder.appendingPathComponent("good.md"), bad = folder.appendingPathComponent("bad.md")
        try FileManager.default.createSymbolicLink(at: good, withDestinationURL: real)
        try FileManager.default.createSymbolicLink(at: bad, withDestinationURL: URL(fileURLWithPath: "/System/Applications/Calculator.app"))
        let directory = folder.appendingPathComponent("folder.md")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        XCTAssertEqual(MarkdownWebView.markdownFile(good)?.lastPathComponent, "real.md")
        XCTAssertNil(MarkdownWebView.markdownFile(bad))
        XCTAssertNil(MarkdownWebView.markdownFile(directory))
    }
}
