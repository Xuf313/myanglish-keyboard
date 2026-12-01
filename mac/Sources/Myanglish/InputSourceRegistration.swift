import Carbon
import Foundation

enum InputSourceRegistration {
    static func run(command: String) -> Int32 {
        let bundleURL = Bundle.main.bundleURL
        switch command {
        case "--register":
            let registerStatus = TISRegisterInputSource(bundleURL as CFURL)
            guard registerStatus == noErr else { return 1 }
            if let source = myanglishSource() { TISEnableInputSource(source) }
            removeLegacyLoginAgent()
            return 0
        case "--disable":
            if let source = myanglishSource() { TISDisableInputSource(source) }
            removeLegacyLoginAgent()
            return 0
        default:
            return 2
        }
    }

    private static let loginAgentLabel = "org.myanglish.inputmethod.Myanglish.login"

    private static var loginAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(loginAgentLabel).plist")
    }

    private static func removeLegacyLoginAgent() {
        try? FileManager.default.removeItem(at: loginAgentURL)
    }

    private static func myanglishSource() -> TISInputSource? {
        guard let bundleID = Bundle.main.bundleIdentifier else { return nil }
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] else { return nil }
        return list.first
    }
}
