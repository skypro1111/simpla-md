import AppKit

enum Clipboard {
    /// Formatted text: HTML and RTF for rich editors, plain text for the rest.
    static func copyRendered(_ source: String, to pasteboard: NSPasteboard = .general) {
        let item = NSPasteboardItem()
        item.setString("<meta charset=\"utf-8\">" + MarkdownRenderer.clipboardHTML(source), forType: .html)
        if let rtf = rtf(source) { item.setData(rtf, forType: .rtf) }
        item.setString(MarkdownRenderer.plainText(source), forType: .string)
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
    }

    static func copyMarkdown(_ source: String, to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString(source, forType: .string)
    }

    private static func rtf(_ source: String) -> Data? {
        // The HTML importer would fetch images synchronously, so raw HTML and images are left out.
        let body = MarkdownRenderer.clipboardHTML(source, allowRawHTML: false)
            .replacingOccurrences(of: "<img[^>]*>", with: "", options: .regularExpression)
        let html = """
        <meta charset="utf-8"><style>body{font:13px Helvetica} code,pre{font-family:Menlo;font-size:12px}
        table{border-collapse:collapse} th,td{border:1px solid #bbb;padding:4px 8px}</style>\(body)
        """
        guard let text = try? NSAttributedString(
            data: Data(html.utf8),
            options: [.documentType: NSAttributedString.DocumentType.html,
                      .characterEncoding: String.Encoding.utf8.rawValue],
            documentAttributes: nil) else { return nil }
        return try? text.data(from: NSRange(location: 0, length: text.length),
                              documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }
}
