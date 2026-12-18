import SwiftUI

struct Controls: View {
    @ObservedObject var session: Session
    let toggle: () -> Void
    let openSettings: () -> Void
    let reveal: () -> Void
    let quit: () -> Void

    @Environment(\.colorScheme) private var scheme
    private var accent: Color {
        scheme == .dark ? Color(red: 0.48, green: 0.86, blue: 0.80)
                        : Color(red: 0.03, green: 0.37, blue: 0.36)
    }
    private var onAccent: Color { scheme == .dark ? Color(white: 0.1) : .white }
    private var permission: String {
        if #available(macOS 27.3, *) { return "System & App Protection Override" }
        if #available(macOS 27, *) { return "Device Control and Data Access" }
        return "Accessibility"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Cat Mode").font(.system(size: 15, weight: .bold, design: .rounded))
                Spacer()
                Button("Quit", action: quit)
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Quit Cat Mode and unlock keyboard")
            }
            .padding(.bottom, 4)
            let asleep = session.locked
            Canvas { context, size in
                context.withCGContext { g in
                    g.scaleBy(x: size.width/240, y: size.height/144)
                    Artwork.cat(in: g, asleep: asleep)
                }
            }
            .frame(width: 170, height: 102)
            .accessibilityHidden(true)
            .padding(.bottom, 12)
            if session.needsAccess { setup } else { dashboard }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(width: 332)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            LinearGradient(colors: [accent.opacity(0.12), .clear], startPoint: .top, endPoint: .center)
        }
    }

    private var setup: some View {
        VStack(spacing: 12) {
            Text("Allow keyboard blocking")
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Text("In **Privacy & Security**, open **\(permission)**.\nClick **+** and select **Cat Mode**.")
                .lineSpacing(2)
            Text("Blocking keys across apps requires broad control of your Mac. Cat Mode never saves or sends your keystrokes.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineSpacing(2)
            actionButton("Open System Settings", icon: "gearshape", action: openSettings)
                .padding(.top, 4)
            Button("Show Cat Mode in Finder", action: reveal)
                .buttonStyle(.plain)
                .foregroundStyle(accent)
                .font(.system(size: 12, weight: .medium))
        }
    }

    private var dashboard: some View {
        VStack(spacing: 0) {
            Text(session.locked ? "Keyboard locked" : "Keyboard unlocked")
                .font(.system(size: 21, weight: .bold, design: .rounded))
            if let warning = session.warning {
                Label(warning, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.medium))
                    .padding(.top, 6)
            } else {
                Text(session.locked ? "Your mouse and trackpad still work." : "All connected keyboards will pause.")
                    .foregroundStyle(.secondary)
                    .padding(.top, 5)
            }
            HStack {
                Label("Auto-unlock", systemImage: "timer")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                if let countdown = session.countdown {
                    Text("\(countdown) left").monospacedDigit().foregroundStyle(accent)
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 8)
            HStack(spacing: 2) {
                ForEach(DurationChoice.allCases, id: \.self) { choice in
                    let selected = session.duration == choice
                    Button {
                        session.select(choice)
                    } label: {
                        Text(choice.label)
                            .font(.system(size: 12, weight: selected ? .semibold : .regular))
                            .foregroundStyle(selected ? onAccent : Color.primary)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(selected ? accent : .clear, in: Capsule())
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(choice == .off ? "Auto-unlock off" : "Unlock after \(choice.rawValue) minutes")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(3)
            .background(.primary.opacity(0.065), in: Capsule())
            .padding(.bottom, 16)
            actionButton(session.locked ? "Unlock keyboard" : "Lock keyboard",
                         icon: session.locked ? "lock.open.fill" : "lock.fill", action: toggle)
            Text("Click the cat to \(session.locked ? "unlock" : "lock"). Right-click for options.")
                .foregroundStyle(.secondary)
                .font(.system(size: 12))
                .padding(.top, 12)
        }
    }

    private func actionButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 40)
                .contentShape(Capsule())
        }
        .buttonStyle(PrimaryButtonStyle(accent: accent, foreground: onAccent))
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let accent: Color
    let foreground: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(accent, in: Capsule())
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}
