import Carbon
import Foundation
import IOKit.hid

enum InputSourceRegistration {
    static func run(command: String) -> Int32 {
        let bundleURL = Bundle.main.bundleURL
        switch command {
        case "--register":
            let registerStatus = TISRegisterInputSource(bundleURL as CFURL)
            guard registerStatus == noErr else { return 1 }
            if let source = myanglishSource() { TISEnableInputSource(source) }
            return writeLoginAgent() ? 0 : 1
        case "--check-input-monitoring":
            return IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted ? 0 : 1
        case "--disable":
            if let source = myanglishSource() { TISDisableInputSource(source) }
            try? FileManager.default.removeItem(at: loginAgentURL)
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

    private static func writeLoginAgent() -> Bool {
        guard let executablePath = Bundle.main.executablePath else { return false }
        let agent: [String: Any] = [
            "Label": loginAgentLabel,
            "ProgramArguments": [executablePath],
            "RunAtLoad": true,
            "LimitLoadToSessionType": "Aqua",
            "ProcessType": "Interactive"
        ]
        do {
            try FileManager.default.createDirectory(at: loginAgentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try PropertyListSerialization.data(fromPropertyList: agent, format: .xml, options: 0)
            try data.write(to: loginAgentURL)
            return true
        } catch {
            return false
        }
    }

    private static func myanglishSource() -> TISInputSource? {
        guard let bundleID = Bundle.main.bundleIdentifier else { return nil }
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] else { return nil }
        return list.first
    }
}
