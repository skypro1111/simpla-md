import Foundation

enum PlainTextFile {
    /// Enough for a preview; keeps Space instant on huge files.
    static let limit = 2_000_000

    static func read(_ url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var data = try handle.read(upToCount: limit + 1) ?? Data()
        guard !isBinary(data) else { throw CocoaError(.fileReadCorruptFile) }
        guard data.count > limit else { return LocalFile.decode(data) }
        // Cut at a line end, so a multi-byte character is never split.
        data = data.prefix(limit)
        if let newline = data.lastIndex(of: 0x0A) { data = data.prefix(through: newline) }
        return LocalFile.decode(data) + "\n… показано лише початок файлу"
    }

    static func isBinary(_ data: Data) -> Bool {
        let hasUTF16Mark = data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])
        return !hasUTF16Mark && data.prefix(8192).contains(0)
    }
}
