import Foundation

enum ActivityLog {
    private static let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Myanglish.log")
    private static let maximumBytes = 200_000

    static func write(_ message: String) {
        let line = Data("\(ISO8601DateFormatter().string(from: Date())) \(message)\n".utf8)
        if let attributes = try? FileManager.default.attributesOfItem(atPath: logURL.path),
           let size = attributes[.size] as? Int, size > maximumBytes {
            try? FileManager.default.removeItem(at: logURL)
        }
        guard let handle = try? FileHandle(forWritingTo: logURL) else {
            try? line.write(to: logURL)
            return
        }
        handle.seekToEndOfFile()
        handle.write(line)
        try? handle.close()
    }
}
