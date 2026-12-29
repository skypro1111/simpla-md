import AppKit
import WebKit
import XCTest

/// Loads a real page, so the CSP, the custom scheme and the navigation policy are all exercised.
final class WebViewTests: XCTestCase {
    @MainActor
    func testRendersPageWithLocalImage() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("тест \(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 30, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("pic.png"))
        let file = folder.appendingPathComponent("demo.md")
        let source = try ProcessInfo.processInfo.environment["SNAPSHOT_SOURCE"].map {
            try String(contentsOfFile: $0, encoding: .utf8)
        } ?? "# Тема\n\n![](pic.png)\n\n<img src=x onerror=\"document.title='ran'\">"

        let webView = MarkdownWebView()
        webView.frame = NSRect(x: 0, y: 0, width: 820, height: 1000)
        let loaded = expectation(description: "loaded")
        webView.onLoad = { loaded.fulfill() }
        webView.show(source, file: file, allowRemoteImages: false)
        await fulfillment(of: [loaded], timeout: 20)

        let heading = try await webView.evaluateJavaScript("document.querySelector('h1').innerText") as? String
        let width = try await webView.evaluateJavaScript("document.querySelector('img').naturalWidth") as? Int
        let title = try await webView.evaluateJavaScript("document.title") as? String
        XCTAssertFalse(try XCTUnwrap(heading).isEmpty)
        XCTAssertEqual(width, 40)
        XCTAssertEqual(title, "")

        if let output = ProcessInfo.processInfo.environment["SNAPSHOT_OUTPUT"] {
            let image = try await webView.takeSnapshot(configuration: nil)
            let png = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
            try png.write(to: URL(fileURLWithPath: output))
        }
    }
}
