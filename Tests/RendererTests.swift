import AppKit
import XCTest

final class RendererTests: XCTestCase {
    func testGFM() {
        let html = MarkdownRenderer.htmlBody("| a | b |\n|---|---|\n| 1 | 2 |\n\n- [x] done\n- [ ] todo\n\n~~old~~")
        XCTAssert(html.contains("<table>"))
        XCTAssert(html.contains("type=\"checkbox\" checked"))
        XCTAssert(html.contains("<del>old</del>"))
    }

    func testHeadingIDs() {
        let html = MarkdownRenderer.htmlBody("# Привіт, світ!\n\n## A `b`\n\n## A `b`")
        XCTAssert(html.contains("<h1 id=\"привіт-світ\">"))
        XCTAssert(html.contains("<h2 id=\"a-b\">"))
        XCTAssert(html.contains("<h2 id=\"a-b-1\">"))
    }

    func testFrontMatter() {
        let (meta, body) = MarkdownRenderer.splitFrontMatter("---\ntitle: X\ntags: [a]\n---\n# Hi\n")
        XCTAssertEqual(meta, "title: X\ntags: [a]")
        XCTAssertEqual(body, "# Hi\n")
        // A horizontal rule at the top is not front matter.
        XCTAssertNil(MarkdownRenderer.splitFrontMatter("---\n\ntext\n\n---\n").frontMatter)
    }

    func testScriptIsFiltered() {
        XCTAssertFalse(MarkdownRenderer.htmlBody("<script>alert(1)</script>").contains("<script>"))
    }

    func testDecoding() {
        XCTAssertEqual(LocalFile.decode(Data([0xEF, 0xBB, 0xBF]) + Data("# ї".utf8)), "# ї")
        XCTAssertEqual(LocalFile.decode("Привіт".data(using: .windowsCP1251)!), "Привіт")
    }

    func testPlainTextFile() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID())")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("ключ: 1\n".utf8).write(to: file)
        XCTAssertEqual(try PlainTextFile.read(file), "ключ: 1\n")
        try Data([0xCF, 0xFA, 0x00, 0x01]).write(to: file)
        XCTAssertThrowsError(try PlainTextFile.read(file))
        try Data(String(repeating: "їжак\n", count: 400_000).utf8).write(to: file)
        let long = try PlainTextFile.read(file)
        XCTAssert(long.hasPrefix("їжак\nїжак\n"))
        XCTAssert(long.hasSuffix("їжак\n\n… показано лише початок файлу"))
    }

    func testPageURLRoundTrip() {
        let file = URL(fileURLWithPath: "/tmp/My Drive/файл #1?.md")
        XCTAssertEqual(LocalFile.fileURL(from: LocalFile.pageURL(for: file))?.path, file.path)
    }

    func testClipboard() throws {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let source = "# Тема\n\n**жирний** текст\n\n- [x] done\n"

        Clipboard.copyRendered(source, to: pasteboard)
        XCTAssert(try XCTUnwrap(pasteboard.string(forType: .html)).contains("<strong>жирний</strong>"))
        XCTAssert(try XCTUnwrap(pasteboard.string(forType: .html)).contains("☑"))
        let plain = try XCTUnwrap(pasteboard.string(forType: .string))
        XCTAssert(plain.contains("жирний текст"), plain)
        let rtf = try XCTUnwrap(NSAttributedString(rtf: XCTUnwrap(pasteboard.data(forType: .rtf)), documentAttributes: nil))
        XCTAssert(rtf.string.contains("жирний текст"))

        Clipboard.copyMarkdown(source, to: pasteboard)
        XCTAssertEqual(pasteboard.string(forType: .string), source)
        XCTAssertNil(pasteboard.data(forType: .rtf))
    }
}
