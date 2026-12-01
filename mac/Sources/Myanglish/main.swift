import AppKit
import InputMethodKit
import MyanglishCore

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
withExtendedLifetime(server) {
    NSApplication.shared.run()
}
