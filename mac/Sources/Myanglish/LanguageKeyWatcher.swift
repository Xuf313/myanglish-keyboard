import AppKit
import Carbon
import IOKit.hid
import MyanglishCore

final class LanguageKeyWatcher {
    static let shared = LanguageKeyWatcher()

    private static let permissionPollInterval: TimeInterval = 3

    private var manager: IOHIDManager?
    private var tracker = LanguageKeyTracker()
    private var permissionTimer: Timer?

    func start() {
        let access = IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)
        ActivityLog.write("started; input monitoring access=\(access.rawValue)")
        if access == kIOHIDAccessTypeGranted {
            openManager()
            return
        }
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        permissionTimer = Timer.scheduledTimer(withTimeInterval: Self.permissionPollInterval, repeats: true) { timer in
            guard Self.freshProcessSeesAccess() else { return }
            timer.invalidate()
            ActivityLog.write("input monitoring granted; restarting to apply it")
            Self.restartSelf()
        }
    }

    private static func freshProcessSeesAccess() -> Bool {
        guard let executableURL = Bundle.main.executableURL else { return false }
        let check = Process()
        check.executableURL = executableURL
        check.arguments = ["--check-input-monitoring"]
        do {
            try check.run()
            check.waitUntilExit()
            return check.terminationStatus == 0
        } catch {
            return false
        }
    }

    private static func restartSelf() {
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? relaunch.run()
        exit(0)
    }

    private func openManager() {
        let hidManager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(hidManager, [
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard
        ] as CFDictionary)
        IOHIDManagerSetInputValueMatching(hidManager, [
            kIOHIDElementUsagePageKey: kHIDPage_KeyboardOrKeypad,
            kIOHIDElementUsageKey: kHIDUsage_KeyboardCapsLock
        ] as CFDictionary)
        IOHIDManagerRegisterInputValueCallback(hidManager, { context, _, _, value in
            guard let context else { return }
            let watcher = Unmanaged<LanguageKeyWatcher>.fromOpaque(context).takeUnretainedValue()
            watcher.handleLanguageKey(isDown: IOHIDValueGetIntegerValue(value) != 0)
        }, Unmanaged.passUnretained(self).toOpaque())
        IOHIDManagerScheduleWithRunLoop(hidManager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        let openResult = IOHIDManagerOpen(hidManager, IOOptionBits(kIOHIDOptionsTypeNone))
        ActivityLog.write("keyboard watcher open result=\(openResult)")
        manager = hidManager
    }

    private func handleLanguageKey(isDown: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        if isDown {
            tracker.keyDown(at: now)
            return
        }
        let action = tracker.keyUp(at: now)
        ActivityLog.write("language key action=\(action)")
        switch action {
        case .switchSource:
            switchSource()
            CapsLockSwitch.turnOffNowAndAfterRelease()
        case .capsLockOn:
            CapsLockSwitch.set(on: true)
        case .capsLockOff:
            CapsLockSwitch.set(on: false)
        case .none:
            break
        }
    }

    private func switchSource() {
        let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let currentID: String = Self.property(current, kTISPropertyInputSourceID) else { return }
        let keyboards = Self.selectableKeyboards()
        let orderedIDs = keyboards.compactMap { Self.property($0, kTISPropertyInputSourceID) as String? }
        guard let nextID = SourceCycle.next(after: currentID, in: orderedIDs),
              let nextIndex = orderedIDs.firstIndex(of: nextID) else { return }
        let selectResult = TISSelectInputSource(keyboards[nextIndex])
        ActivityLog.write("switch \(currentID) -> \(nextID) result=\(selectResult)")
    }

    private static func selectableKeyboards() -> [TISInputSource] {
        let filter = [
            kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
            kTISPropertyInputSourceIsSelectCapable as String: true
        ] as CFDictionary
        return TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] ?? []
    }

    private static func property<Value>(_ source: TISInputSource, _ key: CFString) -> Value? {
        guard let raw = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(raw).takeUnretainedValue() as? Value
    }
}
