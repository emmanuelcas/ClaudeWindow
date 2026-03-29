import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        showMenu()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMenu()
        return false
    }

    func showMenu() {
        NSApp.activate(ignoringOtherApps: true)

        let menu = NSMenu(title: "Claude Code")
        menu.autoenablesItems = false

        for title in ["New Session", "New Session (Bypass Permissions)", "Resume"] {
            let item = NSMenuItem(title: title, action: #selector(menuItemClicked(_:)), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }

        let location = NSEvent.mouseLocation
        menu.popUp(positioning: nil, at: location, in: nil)
    }

    @objc func menuItemClicked(_ sender: NSMenuItem) {
        let dir = getFinderDirectory()
        let cmd: String

        switch sender.title {
        case "New Session":
            cmd = "claude"
        case "New Session (Bypass Permissions)":
            cmd = "claude --dangerously-skip-permissions"
        case "Resume":
            cmd = "claude --resume"
        default:
            return
        }

        openWarpWithCommand(dir: dir, cmd: cmd)
    }

    func getFinderDirectory() -> String {
        let script = """
            tell application "Finder"
                set theWindow to front window
                set theDir to POSIX path of (target of theWindow as alias)
            end tell
            return theDir
        """
        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            let result = appleScript.executeAndReturnError(&error)
            if error == nil, let path = result.stringValue {
                return path
            }
        }
        return NSHomeDirectory()
    }

    func openWarpWithCommand(dir: String, cmd: String) {
        // Check Accessibility trust — prompt if not granted
        if !AXIsProcessTrusted() {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
            AXIsProcessTrustedWithOptions(options)
            return
        }

        // URL-encode the path to handle spaces and special characters
        if let encoded = dir.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: "warp://action/new_window?path=\(encoded)") {
            NSWorkspace.shared.open(url)
        }

        // Wait for Warp to be ready, then type the command using CGEvent
        DispatchQueue.global().async {
            usleep(2_500_000)

            if let warp = NSRunningApplication.runningApplications(withBundleIdentifier: "dev.warp.Warp-Stable").first {
                warp.activate()
                usleep(500_000)
            }

            self.typeString(cmd)
            usleep(200_000)
            self.pressReturn()
        }
    }

    func typeString(_ text: String) {
        let source = CGEventSource(stateID: .hidSystemState)
        for char in text {
            let utf16 = Array(String(char).utf16)
            if let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
               let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) {
                keyDown.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
                keyUp.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
                keyDown.post(tap: .cghidEventTap)
                keyUp.post(tap: .cghidEventTap)
                usleep(10_000) // 10ms between keystrokes
            }
        }
    }

    func pressReturn() {
        let source = CGEventSource(stateID: .hidSystemState)
        if let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x24, keyDown: true),
           let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x24, keyDown: false) {
            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
