import AppKit

/// Read-only document: one window with the rendered file.
final class MarkdownDocument: NSDocument, NSToolbarDelegate {
    private var source = ""
    private let webView = MarkdownWebView()
    private let buttons = CopyButtons()
    private var watcher: FileWatcher?
    private static let copyItem = NSToolbarItem.Identifier("copy")

    override func read(from data: Data, ofType typeName: String) throws {
        source = LocalFile.decode(data)
    }

    override func makeWindowControllers() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 820),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.contentView = webView
        window.contentMinSize = NSSize(width: 480, height: 300)
        window.tabbingMode = .automatic
        window.center()

        let toolbar = NSToolbar(identifier: "document")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        window.toolbar = toolbar
        window.toolbarStyle = .unified

        let controller = NSWindowController(window: window)
        controller.windowFrameAutosaveName = "document"
        controller.shouldCascadeWindows = true
        addWindowController(controller)

        buttons.source = { [weak self] in self?.source ?? "" }
        render()
        if let fileURL {
            watcher = FileWatcher(fileURL) { [weak self] in self?.reload() }
        }
    }

    override func close() {
        watcher = nil
        super.close()
    }

    private func render() {
        guard let fileURL else { return }
        webView.show(source, file: fileURL, allowRemoteImages: true)
    }

    private func reload() {
        guard let fileURL, let text = try? LocalFile.readText(fileURL), text != source else { return }
        source = text
        fileModificationDate = (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.modificationDate] as? Date
        render()
    }

    @objc func copyRendered(_ sender: Any?) { buttons.copyRendered() }
    @objc func copyMarkdown(_ sender: Any?) { buttons.copyMarkdown() }
    @objc func zoomIn(_ sender: Any?) { webView.pageZoom = min(webView.pageZoom * 1.1, 3) }
    @objc func zoomOut(_ sender: Any?) { webView.pageZoom = max(webView.pageZoom / 1.1, 0.5) }
    @objc func zoomReset(_ sender: Any?) { webView.pageZoom = 1 }

    override func printDocument(_ sender: Any?) {
        guard let window = windowControllers.first?.window else { return }
        let operation = webView.printOperation(with: printInfo)
        // WKWebView prints blank pages unless its print view has a size.
        operation.view?.frame = NSRect(origin: .zero, size: printInfo.paperSize)
        operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
    }

    // MARK: - Toolbar

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [.flexibleSpace, Self.copyItem]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier identifier: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        guard identifier == Self.copyItem else { return nil }
        let item = NSToolbarItem(itemIdentifier: identifier)
        item.label = "Копіювати"
        item.view = buttons
        item.visibilityPriority = .high
        return item
    }
}
