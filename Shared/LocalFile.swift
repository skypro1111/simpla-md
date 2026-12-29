import os
import UniformTypeIdentifiers
import WebKit

/// WKWebView does not load file:// resources for HTML strings, so pages live under a custom
/// scheme whose path is the real file path. Relative images and links then resolve naturally.
final class LocalFile: NSObject, WKURLSchemeHandler {
    static let scheme = "simpla-md"
    private static let log = Logger(subsystem: "app.simpla.md", category: "images")

    static func pageURL(for file: URL) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = "local"
        components.path = file.path
        return components.url!
    }

    static func fileURL(from url: URL) -> URL? {
        url.scheme == scheme ? URL(fileURLWithPath: url.path) : nil
    }

    static func readText(_ url: URL) throws -> String {
        decode(try Data(contentsOf: url))
    }

    static func decode(_ data: Data) -> String {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let text = String(data: data, encoding: .utf16) { return text }
        let body = data.starts(with: [0xEF, 0xBB, 0xBF]) ? data.dropFirst(3) : data
        return String(data: body, encoding: .utf8)
            ?? String(data: body, encoding: .windowsCP1251)
            ?? String(decoding: body, as: UTF8.self)
    }

    /// Serves images only: a document must not be able to pull in any other local file.
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let file = Self.fileURL(from: url),
              let type = UTType(filenameExtension: file.pathExtension), type.conforms(to: .image),
              let data = try? Data(contentsOf: file)
        else {
            Self.log.error("Image not loaded: \(task.request.url?.lastPathComponent ?? "", privacy: .public)")
            return task.didFailWithError(URLError(.fileDoesNotExist))
        }
        Self.log.info("Image loaded: \(file.lastPathComponent, privacy: .public), \(data.count) bytes")
        task.didReceive(URLResponse(url: url, mimeType: type.preferredMIMEType,
                                    expectedContentLength: data.count, textEncodingName: nil))
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
