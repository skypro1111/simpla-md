import AppKit
import QuickLookUI
import UniformTypeIdentifiers

/// Markdown is rendered; every other supported type is shown as plain text.
final class PreviewViewController: NSViewController, QLPreviewingController {
    private static let markdownTypes: Set = ["net.daringfireball.markdown", "net.ia.markdown", "public.markdown"]
    private let webView = MarkdownWebView()
    private let buttons = CopyButtons()

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 820, height: 900))
        preferredContentSize = view.frame.size
    }

    func preparePreviewOfFile(at url: URL, completionHandler handler: @escaping (Error?) -> Void) {
        do {
            let type = try url.resourceValues(forKeys: [.contentTypeKey]).contentType
            if let type, Self.markdownTypes.contains(type.identifier) {
                try showMarkdown(url, completionHandler: handler)
            } else {
                showText(try PlainTextFile.read(url))
                handler(nil)
            }
        } catch {
            handler(error)
        }
    }

    private func showMarkdown(_ url: URL, completionHandler handler: @escaping (Error?) -> Void) throws {
        let source = try LocalFile.readText(url)
        for subview in [webView, buttons] as [NSView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            buttons.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            buttons.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            webView.topAnchor.constraint(equalTo: buttons.bottomAnchor, constant: 8),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        buttons.source = { source }
        webView.onLoad = { handler(nil) }
        // No remote images: pressing Space must not contact anyone's server.
        webView.show(source, file: url, allowRemoteImages: false)
    }

    private func showText(_ text: String) {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.frame = view.bounds
        scrollView.autoresizingMask = [.width, .height]
        if let textView = scrollView.documentView as? NSTextView {
            textView.isEditable = false
            textView.isRichText = false
            textView.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            textView.textColor = .textColor
            textView.textContainerInset = NSSize(width: 8, height: 10)
            textView.string = text
        }
        view.addSubview(scrollView)
    }
}
