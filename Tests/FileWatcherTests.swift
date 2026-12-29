import XCTest

final class FileWatcherTests: XCTestCase {
    func testSeesReplaceAndLaterInPlaceWrite() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).md")
        try "one".write(to: file, atomically: false, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: file) }

        var latest = ""
        let watcher = FileWatcher(file) { latest = (try? String(contentsOf: file, encoding: .utf8)) ?? "" }
        func waitFor(_ text: String) {
            wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in latest == text }, object: nil)], timeout: 5)
        }

        try "two".write(to: file, atomically: true, encoding: .utf8) // saves by rename
        waitFor("two")
        let handle = try FileHandle(forWritingTo: file)
        try handle.write(contentsOf: Data("three".utf8))
        try handle.close()
        waitFor("three")
        withExtendedLifetime(watcher) {}
    }
}
