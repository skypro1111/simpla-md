import AppKit

/// "Copy" and "Copy as MD", shared by the app toolbar and the Quick Look preview.
final class CopyButtons: NSStackView {
    var source: () -> String = { "" }

    private lazy var rendered = makeButton("Копіювати", "doc.on.doc", #selector(copyRendered),
                                           "Скопіювати з форматуванням")
    private lazy var markdown = makeButton("Копіювати як MD", "chevron.left.forwardslash.chevron.right",
                                           #selector(copyMarkdown), "Скопіювати вихідний Markdown")

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 8
        addArrangedSubview(rendered)
        addArrangedSubview(markdown)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    @objc func copyRendered() {
        Clipboard.copyRendered(source())
        confirm(rendered, symbol: "doc.on.doc")
    }

    @objc func copyMarkdown() {
        Clipboard.copyMarkdown(source())
        confirm(markdown, symbol: "chevron.left.forwardslash.chevron.right")
    }

    private func makeButton(_ title: String, _ symbol: String, _ action: Selector, _ tip: String) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        button.imagePosition = .imageLeading
        button.bezelStyle = .rounded
        button.toolTip = tip
        button.setAccessibilityLabel(title)
        return button
    }

    /// Swaps only the icon, so the button keeps its width.
    private func confirm(_ button: NSButton, symbol: String) {
        button.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: "Скопійовано")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        }
    }
}
