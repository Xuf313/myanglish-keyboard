import Carbon
import Foundation

let myanglishBundleID = "org.myanglish.inputmethod.Myanglish"

func inputSources(matching filter: [CFString: Any]) -> [TISInputSource] {
    guard let list = TISCreateInputSourceList(filter as CFDictionary, true)?.takeRetainedValue() else { return [] }
    return list as? [TISInputSource] ?? []
}

func property<Value>(_ source: TISInputSource, _ key: CFString) -> Value? {
    guard let raw = TISGetInputSourceProperty(source, key) else { return nil }
    return Unmanaged<AnyObject>.fromOpaque(raw).takeUnretainedValue() as? Value
}

func myanglishSource() -> TISInputSource? {
    inputSources(matching: [kTISPropertyBundleID: myanglishBundleID]).first { property($0, kTISPropertyInputSourceIsSelectCapable) == true }
        ?? inputSources(matching: [kTISPropertyBundleID: myanglishBundleID]).first
}

func requireMyanglish() -> TISInputSource {
    guard let source = myanglishSource() else {
        print("installed=false enabled=false selected=false")
        exit(1)
    }
    return source
}

func check(_ status: OSStatus, _ action: String) {
    if status != noErr {
        print("\(action) failed: \(status)")
        exit(1)
    }
}

let arguments = CommandLine.arguments.dropFirst()
switch arguments.first {
case "register":
    guard let path = arguments.dropFirst().first else { print("usage: register PATH"); exit(2) }
    check(TISRegisterInputSource(URL(fileURLWithPath: path) as CFURL), "register")
case "enable":
    check(TISEnableInputSource(requireMyanglish()), "enable")
case "disable":
    check(TISDisableInputSource(requireMyanglish()), "disable")
case "select":
    if let sourceID = arguments.dropFirst().first {
        guard let source = inputSources(matching: [kTISPropertyInputSourceID: sourceID]).first else { print("no source \(sourceID)"); exit(1) }
        check(TISSelectInputSource(source), "select")
    } else {
        check(TISSelectInputSource(requireMyanglish()), "select")
    }
case "current":
    let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    print(property(current, kTISPropertyInputSourceID) ?? "unknown")
case "status":
    let source = requireMyanglish()
    let enabled: Bool = property(source, kTISPropertyInputSourceIsEnabled) ?? false
    let selected: Bool = property(source, kTISPropertyInputSourceIsSelected) ?? false
    print("installed=true enabled=\(enabled) selected=\(selected)")
default:
    print("usage: input-source.swift register PATH | enable | select [SOURCE_ID] | disable | status | current")
    exit(2)
}
