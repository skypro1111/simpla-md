import Foundation
import cmark_gfm
import cmark_gfm_extensions

/// Markdown (GFM) -> HTML / plain text. Pure functions, no UI.
enum MarkdownRenderer {
    /// HTML fragment for display. Raw HTML is kept (READMEs rely on it); the web view
    /// disables JavaScript and sets a CSP, so it cannot run anything.
    static func htmlBody(_ source: String, allowRawHTML: Bool = true) -> String {
        let (frontMatter, body) = splitFrontMatter(source)
        var html = ""
        if let frontMatter {
            html += "<pre class=\"front-matter\"><code>\(escape(frontMatter))</code></pre>\n"
        }
        let options = CMARK_OPT_FOOTNOTES | (allowRawHTML ? CMARK_OPT_UNSAFE : 0)
        html += parse(body, options: options) { document, extensions in
            cmark_render_html(document, options, extensions)
        }
        return addHeadingIDs(neutralizeHeadTags(html))
    }

    /// `<link rel=preconnect>` and `dns-prefetch` contact a server despite the CSP; `<meta>` and `<base>`
    /// can change how the page behaves. Escaped the same way cmark's tagfilter escapes `<script>`.
    private static func neutralizeHeadTags(_ html: String) -> String {
        html.replacingOccurrences(of: #"<(?=/?(?:link|meta|base)(?:[\s/>]|$))"#, with: "&lt;",
                                  options: [.regularExpression, .caseInsensitive])
    }

    static func plainText(_ source: String) -> String {
        parse(splitFrontMatter(source).body, options: CMARK_OPT_FOOTNOTES) { document, _ in
            cmark_render_plaintext(document, CMARK_OPT_DEFAULT, 0)
        }
    }

    /// Full page for the web view.
    static func page(_ source: String, allowRemoteImages: Bool) -> String {
        let remote = allowRemoteImages ? " https: http:" : ""
        return """
        <!DOCTYPE html><html><head><meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src \(LocalFile.scheme): data:\(remote); style-src 'unsafe-inline'">
        <meta http-equiv="x-dns-prefetch-control" content="off">
        <meta name="color-scheme" content="light dark">
        <style>\(css)</style></head><body><article>\(htmlBody(source))</article></body></html>
        """
    }

    /// HTML for the pasteboard: form controls do not survive pasting, so checkboxes become characters.
    static func clipboardHTML(_ source: String, allowRawHTML: Bool = true) -> String {
        htmlBody(source, allowRawHTML: allowRawHTML)
            .replacingOccurrences(of: #"<input type="checkbox" checked=""[^>]*>"#, with: "☑", options: .regularExpression)
            .replacingOccurrences(of: #"<input type="checkbox"[^>]*>"#, with: "☐", options: .regularExpression)
    }

    static func splitFrontMatter(_ source: String) -> (frontMatter: String?, body: String) {
        let pattern = #"\A---[ \t]*\r?\n((?:[A-Za-z_][^\r\n]*:[^\r\n]*\r?\n)(?:[^\r\n]*\r?\n)*?)---[ \t]*(?:\r?\n|\z)"#
        let text = source as NSString
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: source, range: NSRange(location: 0, length: text.length))
        else { return (nil, source) }
        return (text.substring(with: match.range(at: 1)).trimmingCharacters(in: .newlines),
                text.substring(from: NSMaxRange(match.range)))
    }

    // MARK: - Internals

    private static func parse(
        _ text: String, options: Int32,
        render: (UnsafeMutablePointer<cmark_node>, UnsafeMutablePointer<cmark_llist>?) -> UnsafeMutablePointer<CChar>?
    ) -> String {
        cmark_gfm_core_extensions_ensure_registered()
        guard let parser = cmark_parser_new(options) else { return "" }
        defer { cmark_parser_free(parser) }
        for name in ["table", "strikethrough", "autolink", "tasklist", "tagfilter"] {
            if let ext = cmark_find_syntax_extension(name) {
                cmark_parser_attach_syntax_extension(parser, ext)
            }
        }
        cmark_parser_feed(parser, text, text.utf8.count)
        guard let document = cmark_parser_finish(parser) else { return "" }
        defer { cmark_node_free(document) }
        guard let output = render(document, cmark_parser_get_syntax_extensions(parser)) else { return "" }
        defer { free(output) }
        return String(cString: output)
    }

    /// GitHub-style ids, so tables of contents (`[x](#heading)`) work.
    private static func addHeadingIDs(_ html: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: #"<h([1-6])>(.*?)</h\1>"#, options: .dotMatchesLineSeparators)
        else { return html }
        let text = html as NSString
        var result = "", position = 0, seen: [String: Int] = [:]
        for match in regex.matches(in: html, range: NSRange(location: 0, length: text.length)) {
            let level = text.substring(with: match.range(at: 1))
            let content = text.substring(with: match.range(at: 2))
            var id = slug(content)
            let count = seen[id, default: 0]
            seen[id] = count + 1
            if count > 0 { id += "-\(count)" }
            result += text.substring(with: NSRange(location: position, length: match.range.location - position))
            result += "<h\(level) id=\"\(id)\">\(content)</h\(level)>"
            position = NSMaxRange(match.range)
        }
        return result + text.substring(from: position)
    }

    static func slug(_ headingHTML: String) -> String {
        let text = headingHTML
            .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&[a-z]+;", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return String(text.compactMap { character -> Character? in
            if character.isLetter || character.isNumber || character == "-" || character == "_" { return character }
            return character.isWhitespace ? "-" : nil
        })
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static let css = """
    :root { --fg:#1f2328; --muted:#59636e; --bg:#ffffff; --code:#f3f4f6; --line:#d1d9e0; --link:#0969da; }
    @media (prefers-color-scheme: dark) {
      :root { --fg:#e6e8eb; --muted:#9198a1; --bg:#1e1f22; --code:#2a2c30; --line:#3d444d; --link:#6cb0ff; }
    }
    html { background:var(--bg); }
    body { margin:0; color:var(--fg); font:15px/1.6 -apple-system, sans-serif; overflow-wrap:break-word; }
    article { max-width:820px; margin:0 auto; padding:24px 32px 64px; }
    article > :first-child { margin-top:0; }
    h1,h2,h3,h4,h5,h6 { line-height:1.25; margin:1.6em 0 .6em; font-weight:600; }
    h1 { font-size:2em; } h2 { font-size:1.5em; } h3 { font-size:1.25em; } h4,h5,h6 { font-size:1em; }
    h1,h2 { padding-bottom:.3em; border-bottom:1px solid var(--line); }
    h6 { color:var(--muted); }
    p,ul,ol,blockquote,pre,table { margin:0 0 1em; }
    ul,ol { padding-left:1.8em; } li > ul, li > ol { margin-bottom:0; } li + li { margin-top:.25em; }
    li:has(> input[type=checkbox]), li:has(> p > input[type=checkbox]) { list-style:none; }
    li > input[type=checkbox], li > p > input[type=checkbox] { margin:0 .4em 0 -1.5em; }
    a { color:var(--link); text-decoration:none; } a:hover { text-decoration:underline; }
    blockquote { margin-left:0; padding:0 1em; color:var(--muted); border-left:4px solid var(--line); }
    code,kbd { font:.875em/1.5 ui-monospace, Menlo, monospace; background:var(--code); padding:.15em .35em; border-radius:5px; }
    pre { background:var(--code); padding:14px 16px; border-radius:8px; overflow-x:auto; }
    pre code { background:none; padding:0; white-space:pre; overflow-wrap:normal; }
    .front-matter { color:var(--muted); }
    table { border-collapse:collapse; display:block; max-width:100%; overflow-x:auto; }
    th,td { border:1px solid var(--line); padding:6px 12px; } th { background:var(--code); font-weight:600; }
    img { max-width:100%; } hr { border:0; border-top:1px solid var(--line); margin:2em 0; }
    .footnotes { font-size:.875em; color:var(--muted); border-top:1px solid var(--line); margin-top:3em; padding-top:1em; }
    @media print { article { max-width:none; padding:0; } pre code { white-space:pre-wrap; } }
    """
}
