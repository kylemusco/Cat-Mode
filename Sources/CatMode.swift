import AppKit
import SwiftUI

@main @MainActor
final class CatMode: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = CatMode()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let session = Session(blocker: KeyboardBlocker())
    private let panel = NSPopover()
    private var timer: Timer?
    private var activity: NSObjectProtocol?
    private let awake = icon(asleep: false)
    private let sleeping = icon(asleep: true)

    private static func icon(asleep: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 26, height: 18), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            if !asleep { g.translateBy(x: 3, y: 0) }
            Artwork.status(in: g, asleep: asleep)
            return true
        }
        image.isTemplate = true
        return image
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let button = item.button else { NSApp.terminate(nil); return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.setAccessibilityLabel("Cat Mode")
        panel.behavior = .transient
        panel.contentViewController = NSHostingController(rootView: Controls(
            session: session,
            toggle: { [weak self] in self?.toggle() },
            openSettings: { [weak self] in self?.openSettings() },
            reveal: { NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL]) },
            quit: { NSApp.terminate(nil) }
        ))
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(releaseKeyboard), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(releaseKeyboard), name: .init("com.apple.screenIsLocked"), object: nil)
        updateStatus()
        DispatchQueue.main.async { self.showControls(retries: 5) }
    }

    func applicationWillTerminate(_ notification: Notification) {
        releaseKeyboard()
    }

    // A mouse-only escape hatch if the menu bar is hidden or crowded.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if session.locked { releaseKeyboard() }
        showControls()
        return false
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            if panel.isShown { panel.performClose(nil) } else { showControls() }
        } else {
            toggle()
        }
    }

    private func toggle() {
        session.toggle()
        updateStatus()
        if session.needsAccess || session.warning != nil { showControls() }
        else { panel.performClose(nil) }
    }

    private func showControls(retries: Int = 0) {
        guard !panel.isShown, let button = item.button else { return }
        session.refreshAccess()
        updateStatus()
        NSApp.activate()
        panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

        // At launch the status item may still be offscreen, so AppKit ignores show().
        guard panel.isShown else {
            if retries > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.showControls(retries: retries - 1)
                }
            }
            return
        }

        // Keep AppKit's horizontal anchor but clear the menu bar on this display.
        guard let window = panel.contentViewController?.view.window,
              let screen = window.screen ?? button.window?.screen else { return }
        let top = min(screen.visibleFrame.maxY, screen.frame.maxY - NSStatusBar.system.thickness) - 3
        if window.frame.maxY > top {
            window.setFrameTopLeftPoint(NSPoint(x: window.frame.minX, y: top))
        }
    }

    private func openSettings() {
        session.refreshAccess()
        if !session.needsAccess { return }
        panel.performClose(nil)
        // Only ask for the permission from a deliberate click in setup.
        if CGRequestPostEventAccess() {
            showControls()
            return
        }
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        if !NSWorkspace.shared.open(url) {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        }
    }

    @objc private func releaseKeyboard() {
        session.unlock()
        updateStatus()
    }

    @objc private func tick() {
        session.tick()
        updateStatus()
    }

    private func updateStatus() {
        if session.locked && timer == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep,
                                                           reason: "Maintain keyboard lock and auto-unlock timer")
            let timer = Timer(timeInterval: 1, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        } else if !session.locked, let timer {
            timer.invalidate()
            self.timer = nil
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = nil
        }
        guard let button = item.button else { return }
        let label: String
        if let warning = session.warning {
            label = warning
            button.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: warning)
        } else {
            button.image = session.locked ? sleeping : awake
            if session.needsAccess { label = "Set up Cat Mode" }
            else if session.locked { label = "Click to unlock" + (session.countdown.map { " · \($0) left" } ?? "") }
            else { label = "Click to lock the keyboard" }
        }
        button.toolTip = label + "\nRight-click for options"
        button.setAccessibilityValue(label)
    }
}
