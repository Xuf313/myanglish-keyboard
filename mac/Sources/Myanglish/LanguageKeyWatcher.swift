import AppKit
import Carbon
import IOKit.hid
import MyanglishCore

final class LanguageKeyWatcher {
    static let shared = LanguageKeyWatcher()

    private static let latinFallbackID = "com.apple.keylayout.ABC"
    private static let permissionPollInterval: TimeInterval = 3

    private var manager: IOHIDManager?
    private var tracker = LanguageKeyTracker()
    private var history = SwitchHistory(
        defaultLatin: LanguageKeyWatcher.latinFallbackID,
        defaultNonLatin: Bundle.main.bundleIdentifier ?? "org.myanglish.inputmethod.Myanglish"
    )
    private var permissionTimer: Timer?

    func start() {
        recordCurrentSource()
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            queue: .main
        ) { [weak self] _ in self?.recordCurrentSource() }
        if IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted {
            openManager()
            return
        }
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        permissionTimer = Timer.scheduledTimer(withTimeInterval: Self.permissionPollInterval, repeats: true) { [weak self] timer in
            guard IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted else { return }
            timer.invalidate()
            self?.openManager()
        }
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
        if openResult != kIOReturnSuccess {
            NSLog("Myanglish language key watcher could not open keyboard: %d", openResult)
        }
        manager = hidManager
    }

    private func handleLanguageKey(isDown: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        if isDown {
            tracker.keyDown(at: now)
            return
        }
        switch tracker.keyUp(at: now) {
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
        let targetID = history.target(fromLatin: Self.isLatin(current))
        guard let target = Self.source(withID: targetID) ?? Self.source(withID: Self.latinFallbackID) else { return }
        TISSelectInputSource(target)
    }

    private func recordCurrentSource() {
        let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let sourceID: String = Self.property(current, kTISPropertyInputSourceID) else { return }
        history.record(sourceID: sourceID, isLatin: Self.isLatin(current))
    }

    private static func isLatin(_ source: TISInputSource) -> Bool {
        property(source, kTISPropertyInputSourceIsASCIICapable) ?? false
    }

    private static func source(withID sourceID: String) -> TISInputSource? {
        let filter = [kTISPropertyInputSourceID as String: sourceID] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] else { return nil }
        return list.first
    }

    private static func property<Value>(_ source: TISInputSource, _ key: CFString) -> Value? {
        guard let raw = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(raw).takeUnretainedValue() as? Value
    }
}
