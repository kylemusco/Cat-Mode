import Foundation
import Combine

enum DurationChoice: Int, CaseIterable {
    case off = 0, five = 5, fifteen = 15, thirty = 30, hour = 60
    var label: String {
        switch self {
        case .off: "Off"
        case .hour: "1 hr"
        default: "\(rawValue) min"
        }
    }
}

@MainActor
final class Session: ObservableObject {
    private let blocker: KeyboardBlocking
    private let defaults: UserDefaults
    private let now: () -> TimeInterval
    private var deadline: TimeInterval?
    @Published private(set) var locked = false
    @Published private(set) var needsAccess: Bool
    @Published private(set) var warning: String?
    @Published private(set) var duration: DurationChoice
    @Published private(set) var remaining: Int?

    init(blocker: KeyboardBlocking, defaults: UserDefaults = .standard,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.blocker = blocker
        self.defaults = defaults
        self.now = now
        duration = DurationChoice(rawValue: defaults.integer(forKey: "minutes")) ?? .off
        needsAccess = !blocker.permitted
    }

    func refreshAccess() {
        needsAccess = !blocker.permitted
        if needsAccess && locked { unlock() }
    }

    func toggle() {
        if locked { unlock(); return }
        refreshAccess()
        warning = nil
        guard !needsAccess else { return }
        guard !blocker.secureInput else {
            warning = "Secure Input is on. Click outside the password field and try again."
            return
        }
        guard blocker.start() else {
            refreshAccess()
            warning = "Couldn’t block keys. Check permissions, then quit and reopen Cat Mode."
            return
        }
        locked = true
        resetTimer()
    }

    func unlock() {
        blocker.stop()
        locked = false
        warning = nil
        deadline = nil
        remaining = nil
    }

    func select(_ choice: DurationChoice) {
        guard duration != choice else { return }
        duration = choice
        defaults.set(choice.rawValue, forKey: "minutes")
        resetTimer()
    }

    private func resetTimer() {
        remaining = locked && duration != .off ? duration.rawValue * 60 : nil
        deadline = remaining.map { now() + Double($0) }
    }

    func tick() {
        guard locked else { return }
        guard blocker.active && blocker.permitted else {
            unlock()
            refreshAccess()
            warning = "macOS stopped blocking keys. Click the cat to try again."
            return
        }
        if let deadline {
            let left = Int(ceil(deadline - now()))
            guard left > 0 else { unlock(); return }
            remaining = left
        }
        // Password fields can temporarily bypass an otherwise healthy session tap.
        let message = blocker.secureInput ? "Secure Input is on. Keys may reach this field." : nil
        if warning != message { warning = message }
    }

    var countdown: String? {
        remaining.map { String(format: "%d:%02d", $0 / 60, $0 % 60) }
    }
}
