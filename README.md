# Cat Mode

Tired of your cat laying on your laptop and ruining everything? **Those days are over!** Cat Mode is a Mac app that disables your keyboard so kitty can press as many keys as they'd like. Click the cat in the Mac menu bar to pause typing and shortcuts. Click again to unlock. Your screen stays visible, and your mouse and trackpad keep working.

<p align="center">
  <img src="https://kylemusco.github.io/images/catmode/menu.png" width="250" alt="Cat Mode in light mode with the keyboard unlocked and auto-unlock off">
  <img src="https://kylemusco.github.io/images/catmode/shirl.png" width="300" alt="Satisfied customer">
</p>

## Install from source

You need **macOS 14 or later** and a recent version of Xcode or the Xcode Command Line Tools. If you need the tools, run `xcode-select --install` in Terminal and finish the installation first.

1. Clone this repository or choose **Code → Download ZIP** on GitHub and unzip it.
2. Open Terminal, type `cd` followed by a space, drag the project folder into Terminal, and press Return.
3. Build the app and reveal it in Finder.

   ```sh
   ./Scripts/build.sh
   open -R ".build/Cat Mode.app"
   ```

4. Drag **Cat Mode.app** into **Applications** and open it from there. Look for the cat in your menu bar. The app starts unlocked and has no Dock icon.

The build script signs the app locally for your Mac. When updating, quit the old copy before replacing it. macOS may ask for permission again after a rebuild.

## Allow keyboard blocking

Click **Open System Settings** in Cat Mode. Under **Privacy & Security**, open the section shown in the app and add Cat Mode with **+** if needed.

| macOS version | Settings section |
| --- | --- |
| 27.3 or later | System & App Protection Override |
| 27.0–27.2 | Device Control and Data Access |
| 14 through 26 | Accessibility |

macOS groups system-wide input filtering with powerful permissions that can let an app control your Mac. Review [Apple’s explanation of the permission](https://support.apple.com/en-us/149699) before granting access. Limiting access to individual apps may prevent the keyboard lock from working. Cat Mode does not need Full Disk Access.

To try it out, open a blank TextEdit document, click the cat, and type a few letters. The page should stay blank. Click the sleeping cat and check that typing resumes. If setup still appears, quit and reopen the installed copy.

## Controls

| Menu bar icon | What to do |
| --- | --- |
| Awake cat | Click to lock the keyboard. |
| Sleeping cat | Click to unlock immediately. |
| Warning triangle | Right-click to check why blocking is limited or unavailable. |

**Right-click** the icon to quit or choose an auto-unlock timer of 5, 15, 30, or 60 minutes. The timer starts off. Changing the duration while locked restarts the countdown. Cat Mode remembers your selection.

**If you can’t see the icon**, move the pointer to the top of the screen or open Cat Mode again from Finder to unlock. Quitting the app, locking the screen, switching users, or putting the display or Mac to sleep also releases the keyboard.

The power button, Touch ID, some system shortcuts, and password fields using Secure Input may still respond. Use the macOS lock screen when you leave your Mac unattended.

## Privacy

[The keyboard filter](Sources/KeyboardBlocker.swift) runs only while locked. It discards key events without reading typed characters. It also clears keyboard modifiers from clicks, drags, and scrolling so a paw on Command won’t change a click. The app never saves or sends keystrokes and makes no network requests.

## Development

Run `./Scripts/test.sh` to test the filter and timer with simulated events. Tests never block the live keyboard or request permissions. Add `--preview` to render the setup, unlocked, and locked views in `.build/`.

The [GitHub Actions workflow](.github/workflows/ci.yml) builds the app, checks its signature, and runs the tests on macOS for pushes and pull requests.

## License

[MIT](LICENSE)