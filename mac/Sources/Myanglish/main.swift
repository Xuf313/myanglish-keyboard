import AppKit
import InputMethodKit
import MyanglishCore

if let command = CommandLine.arguments.dropFirst().first, command.hasPrefix("--") {
    exit(InputSourceRegistration.run(command: command))
}

if let bundleID = Bundle.main.bundleIdentifier,
   NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains(where: { $0.processIdentifier != getpid() }) {
    exit(0)
}

if let resources = Bundle.main.resourceURL {
    do {
        EngineHolder.shared = try MyanglishEngine(
            scriptURL: resources.appendingPathComponent("myanglish-engine.js"),
            dataURL: resources.appendingPathComponent("data.json")
        )
    } catch {
        NSLog("Myanglish engine failed to load: %@", String(describing: error))
    }
}

let server = IMKServer(name: "Myanglish_Connection", bundleIdentifier: Bundle.main.bundleIdentifier)
LanguageKeyWatcher.shared.start()
withExtendedLifetime(server) {
    NSApplication.shared.run()
}
