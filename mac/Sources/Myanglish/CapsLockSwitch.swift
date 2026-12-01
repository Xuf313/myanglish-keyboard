import Foundation
import IOKit
import IOKit.hid

enum CapsLockSwitch {
    private static let connection: io_connect_t? = {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var opened: io_connect_t = 0
        return IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &opened) == KERN_SUCCESS ? opened : nil
    }()

    private static let releaseDelay: TimeInterval = 0.3

    static func turnOffNowAndAfterRelease() {
        turnOff()
        DispatchQueue.main.asyncAfter(deadline: .now() + releaseDelay) { turnOff() }
    }

    static func turnOff() {
        set(on: false)
    }

    static func set(on: Bool) {
        guard let connection else { return }
        IOHIDSetModifierLockState(connection, Int32(kIOHIDCapsLockState), on)
    }
}
