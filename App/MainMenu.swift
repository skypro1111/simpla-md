import AppKit

enum MainMenu {
    static func make() -> NSMenu {
        let main = NSMenu()

        add(to: main, "Simpla MD", [
            item("Про Simpla MD", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            .separator(),
            item("Відкривати .md у Simpla MD за замовчуванням", #selector(AppDelegate.makeDefault(_:))),
            .separator(),
            item("Сховати Simpla MD", #selector(NSApplication.hide(_:)), "h"),
            item("Завершити Simpla MD", #selector(NSApplication.terminate(_:)), "q"),
        ])
        let recent = NSMenuItem(title: "Недавні", action: nil, keyEquivalent: "")
        recent.submenu = NSMenu(title: "Недавні")
        recent.submenu?.addItem(item("Очистити меню", #selector(NSDocumentController.clearRecentDocuments(_:))))
        add(to: main, "Файл", [
            item("Відкрити…", #selector(NSDocumentController.openDocument(_:)), "o"),
            recent,
            .separator(),
            item("Закрити", #selector(NSWindow.performClose(_:)), "w"),
            item("Друк…", #selector(NSDocument.printDocument(_:)), "p"),
        ])
        add(to: main, "Редагування", [
            item("Копіювати виділене", #selector(NSText.copy(_:)), "c"),
            item("Виділити все", #selector(NSText.selectAll(_:)), "a"),
            .separator(),
            item("Копіювати документ", #selector(MarkdownDocument.copyRendered(_:)), "c", [.command, .shift]),
            item("Копіювати документ як MD", #selector(MarkdownDocument.copyMarkdown(_:)), "c", [.command, .option]),
        ])
        add(to: main, "Вигляд", [
            item("Збільшити", #selector(MarkdownDocument.zoomIn(_:)), "+"),
            item("Зменшити", #selector(MarkdownDocument.zoomOut(_:)), "-"),
            item("Фактичний розмір", #selector(MarkdownDocument.zoomReset(_:)), "0"),
        ])
        NSApp.windowsMenu = add(to: main, "Вікно", [
            item("Згорнути", #selector(NSWindow.performMiniaturize(_:)), "m"),
        ])
        return main
    }

    @discardableResult
    private static func add(to main: NSMenu, _ title: String, _ items: [NSMenuItem]) -> NSMenu {
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        let holder = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        holder.submenu = menu
        main.addItem(holder)
        return menu
    }

    private static func item(_ title: String, _ action: Selector, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }
}
