import AppKit
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Called only when the app starts (or is reactivated) without a document.
    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        NSDocumentController.shared.openDocument(nil)
        return true
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    @objc func makeDefault(_ sender: Any?) {
        guard let type = UTType("net.daringfireball.markdown") else { return }
        NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: type) { error in
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = error == nil
                    ? "Файли .md тепер відкриваються в Simpla MD" : "Не вдалося змінити програму за замовчуванням"
                alert.informativeText = error?.localizedDescription ?? ""
                alert.runModal()
            }
        }
    }
}
