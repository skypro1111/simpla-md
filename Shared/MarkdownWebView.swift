import AppKit
import WebKit

final class MarkdownWebView: WKWebView, WKNavigationDelegate {
    var onLoad: (() -> Void)?
    private var pageURL: URL?
    private var pendingScroll: Double?

    init() {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.websiteDataStore = .nonPersistent()
        configuration.setURLSchemeHandler(LocalFile(), forURLScheme: LocalFile.scheme)
        super.init(frame: .zero, configuration: configuration)
        navigationDelegate = self
        allowsMagnification = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func show(_ source: String, file: URL, allowRemoteImages: Bool) {
        let url = LocalFile.pageURL(for: file)
        let html = MarkdownRenderer.page(source, allowRemoteImages: allowRemoteImages)
        guard pageURL == url else {
            pageURL = url
            loadHTMLString(html, baseURL: url)
            return
        }
        // Same file changed on disk: keep the reading position.
        evaluateJavaScript("window.scrollY") { [weak self] value, _ in
            self?.pendingScroll = value as? Double
            self?.loadHTMLString(html, baseURL: url)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let scroll = pendingScroll {
            pendingScroll = nil
            evaluateJavaScript("window.scrollTo(0, \(scroll))")
        }
        onLoad?()
        onLoad = nil
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard action.navigationType == .linkActivated, let url = action.request.url else {
            // Only our own loadHTMLString; blocks <meta refresh>, forms and the like.
            let allowed = action.navigationType == .other && action.request.url == pageURL
                || action.navigationType == .backForward
            return decisionHandler(allowed ? .allow : .cancel)
        }
        if url.fragment != nil, url.path == pageURL?.path, url.scheme == LocalFile.scheme {
            return decisionHandler(.allow)
        }
        decisionHandler(.cancel)
        open(url)
    }

    private func open(_ url: URL) {
        if let file = LocalFile.fileURL(from: url) {
            // Never launch arbitrary files from a document: Markdown opens here, the rest is shown in Finder.
            if let markdown = Self.markdownFile(file),
               let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "app.simpla.md") {
                NSWorkspace.shared.open([markdown], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([file])
            }
        } else if ["http", "https", "mailto"].contains(url.scheme?.lowercased() ?? "") {
            NSWorkspace.shared.open(url)
        }
    }

    /// The real file behind a link, if it is a regular Markdown file. A symlink named `notes.md`
    /// can point at an app, so the check is made on what it resolves to.
    static func markdownFile(_ url: URL) -> URL? {
        let file = url.resolvingSymlinksInPath()
        guard ["md", "markdown", "mdown", "mkd"].contains(file.pathExtension.lowercased()),
              (try? file.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true
        else { return nil }
        return file
    }
}
