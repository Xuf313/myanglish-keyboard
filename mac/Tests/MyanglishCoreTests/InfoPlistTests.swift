import Foundation
import Testing

private let infoPlistURL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("../../Resources/Info.plist")
    .standardized

@Test func repertoireIsBurmeseOnlySoCapsLockSwitchesToIt() throws {
    let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: infoPlistURL), format: nil) as? [String: Any]
    #expect(plist?["tsInputMethodCharacterRepertoireKey"] as? [String] == ["Mymr"])
}
