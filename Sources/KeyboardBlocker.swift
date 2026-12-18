import AppKit
import Carbon.HIToolbox
import IOKit.hidsystem

/// This filter never reads a key code, string, or pointer location.
enum InputFilter {
    static let systemDefined = UInt32(NSEvent.EventType.systemDefined.rawValue)
    static let keys: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
    static let pointer: [CGEventType] = [
        .leftMouseDown, .leftMouseUp, .leftMouseDragged,
        .rightMouseDown, .rightMouseUp, .rightMouseDragged,
        .otherMouseDown, .otherMouseUp, .otherMouseDragged, .scrollWheel,
    ]
    static let keyboardMask = mask(keys)
    static let eventMask = keyboardMask | mask(pointer) | (CGEventMask(1) << systemDefined)

    private static func mask(_ types: [CGEventType]) -> CGEventMask {
        types.reduce(0) { $0 | (CGEventMask(1) << $1.rawValue) }
    }

    // Held keys can still modify a click even when the flagsChanged event was suppressed.
    private static let modifiers: CGEventFlags = [
        .maskAlphaShift, .maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn,
        CGEventFlags(rawValue: UInt64(NX_DEVICELCTLKEYMASK | NX_DEVICERCTLKEYMASK |
            NX_DEVICELSHIFTKEYMASK | NX_DEVICERSHIFTKEYMASK | NX_DEVICELALTKEYMASK |
            NX_DEVICERALTKEYMASK | NX_DEVICELCMDKEYMASK | NX_DEVICERCMDKEYMASK)),
    ]

    static func filter(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if keys.contains(type) { return nil }
        if type.rawValue == systemDefined,
           NSEvent(cgEvent: event)?.subtype.rawValue == Int16(NX_SUBTYPE_AUX_CONTROL_BUTTONS) {
            return nil
        }
        if pointer.contains(type), !event.flags.isDisjoint(with: modifiers) {
            event.flags.subtract(modifiers)
        }
        return Unmanaged.passUnretained(event)
    }
}

@MainActor
protocol KeyboardBlocking {
    var permitted: Bool { get }
    var active: Bool { get }
    var secureInput: Bool { get }
    func start() -> Bool
    func stop()
}

@MainActor
final class KeyboardBlocker: KeyboardBlocking {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    var permitted: Bool { CGPreflightPostEventAccess() }
    var secureInput: Bool { IsSecureEventInputEnabled() }
    var active: Bool {
        guard let tap else { return false }
        return CFMachPortIsValid(tap) && CGEvent.tapIsEnabled(tap: tap)
    }

    func start() -> Bool {
        stop()
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: InputFilter.eventMask,
            callback: { _, type, event, _ in
                // macOS may disable the tap. Leave it off. Session checks its health
                // on the next tick, including while a menu or a drag is in progress.
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { return nil }
                return InputFilter.filter(type, event)
            }, userInfo: nil
        ) else { return false }
        tap = port
        guard let source = CFMachPortCreateRunLoopSource(nil, port, 0) else {
            stop()
            return false
        }
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        guard active && hasKeyboardEvents() else {
            stop()
            return false
        }
        return true
    }

    // Core Graphics can silently remove key events from the requested mask.
    // Never indicate a lock if the resulting tap only handles pointer events.
    private func hasKeyboardEvents() -> Bool {
        var count: UInt32 = 0
        guard CGGetEventTapList(0, nil, &count) == .success else { return false }
        var list = Array(repeating: CGEventTapInformation(), count: Int(count) + 8)
        guard CGGetEventTapList(UInt32(list.count), &list, &count) == .success else { return false }
        return list.prefix(Int(count)).contains {
            $0.tappingProcess == getpid() && $0.tapPoint == .cgSessionEventTap &&
            $0.options == .defaultTap &&
            ($0.eventsOfInterest & InputFilter.keyboardMask) == InputFilter.keyboardMask
        }
    }

    func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
    }
}
