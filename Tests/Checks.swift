import SwiftUI
import IOKit.hidsystem

@MainActor final class MockKeyboard: KeyboardBlocking {
    var permitted = false
    var active = false
    var secureInput = false
    var canStart = true
    func start() -> Bool {
        precondition(permitted && !secureInput && !active)
        active = canStart
        return active
    }
    func stop() { active = false }
}

/// No event tap, posted event, or permission request is used by these checks.
@main @MainActor
struct Checks {
    static func main() throws {
        let name = "CatModeTests.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let keyboard = MockKeyboard()
        var now: TimeInterval = 100
        let session = Session(blocker: keyboard, defaults: defaults, now: { now })
        session.toggle()
        precondition(session.needsAccess && !session.locked && !keyboard.active)
        keyboard.permitted = true
        keyboard.canStart = false
        session.toggle()
        precondition(!session.locked && session.warning != nil)
        keyboard.secureInput = true
        keyboard.canStart = true
        session.toggle()
        precondition(!session.locked && session.warning != nil)
        keyboard.secureInput = false
        session.toggle()
        precondition(session.locked && keyboard.active && session.warning == nil)
        now += 36000
        session.tick()
        precondition(session.locked && session.remaining == nil)
        session.select(.fifteen)
        precondition(session.countdown == "15:00")
        now += 47.25
        session.tick()
        precondition(session.countdown == "14:13")
        session.select(.off)
        precondition(session.remaining == nil && session.locked)
        session.select(.five)
        now += 299.1
        session.tick()
        precondition(session.countdown == "0:01")
        now += 0.95
        session.tick()
        precondition(!session.locked && !keyboard.active && session.remaining == nil)
        session.toggle()
        precondition(session.countdown == "5:00")
        session.toggle()
        precondition(!session.locked && !keyboard.active)
        session.toggle()
        keyboard.secureInput = true
        session.tick()
        precondition(session.locked && session.warning != nil)
        keyboard.secureInput = false
        session.tick()
        precondition(session.warning == nil)
        keyboard.active = false
        session.tick()
        precondition(!session.locked && session.warning != nil)
        session.toggle()
        keyboard.permitted = false
        session.tick()
        precondition(session.needsAccess && !session.locked && !keyboard.active)
        precondition(Session(blocker: keyboard, defaults: defaults).duration == .five)
        print("PASS  Access, failed lock, secure fields, manual unlock, timed unlock, interruption, preferences")
        testEvents()
        if CommandLine.arguments.contains("--preview") {
            try previews(session, keyboard)
        }
    }

    static func testEvents() {
        let key = CGEvent(keyboardEventSource: nil, virtualKey: 12, keyDown: true)!
        key.flags = [.maskCommand, .maskShift]
        for type in [CGEventType.keyDown, .keyUp, .flagsChanged] {
            precondition(InputFilter.filter(type, key) == nil)
            precondition(InputFilter.eventMask & (1 << type.rawValue) != 0)
        }
        for type in InputFilter.pointer + [.mouseMoved] {
            let event = CGEvent(source: nil)!
            event.type = type
            event.flags = [.maskCommand, .maskAlternate, .maskControl, .maskShift, .maskNonCoalesced]
            let result = InputFilter.filter(type, event)?.takeUnretainedValue()
            precondition(result === event)
            if type != .mouseMoved {
                precondition(result?.flags == .maskNonCoalesced)
            }
        }
        for subtype: Int16 in [8, 7] {
            let event = NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [],
                                           timestamp: 0, windowNumber: 0, context: nil, subtype: subtype,
                                           data1: 0, data2: 0)!.cgEvent!
            let blocked = InputFilter.filter(event.type, event) == nil
            precondition(blocked == (subtype == Int16(NX_SUBTYPE_AUX_CONTROL_BUTTONS)))
        }
        print("PASS  Keys, shortcuts, modifier changes, media controls, other system events, mouse and scroll")
    }

    static func previews(_ session: Session, _ keyboard: MockKeyboard) throws {
        func render(_ name: String, _ scheme: ColorScheme) throws {
            let view = Controls(session: session, toggle: {}, openSettings: {}, reveal: {}, quit: {})
                .background(scheme == .light ? Color(white: 0.98) : Color(white: 0.12))
                .environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image = NSBitmapImageRep(cgImage: renderer.cgImage!)
            try image.representation(using: .png, properties: [:])!
                .write(to: URL(fileURLWithPath: ".build/\(name).png"))
        }
        try render("setup", .light)
        keyboard.permitted = true
        session.toggle()
        try render("locked", .dark)
        session.unlock()
        session.select(.off)
        try render("ready", .light)
        print("PASS  Rendered setup, locked, and unlocked views")
    }
}
