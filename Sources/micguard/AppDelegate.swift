import AppKit
import CoreAudio

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var teardown: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        teardown = AudioInput.observeChanges { [weak self] in
            self?.updateIcon()
        }
        updateIcon()
    }

    func applicationWillTerminate(_ notification: Notification) {
        teardown?()
    }

    /// Reflects mic state in the menu bar: red when in use, slashed when muted.
    private func updateIcon() {
        guard let button = statusItem.button else { return }
        guard let device = AudioInput.defaultInputDeviceID() else {
            button.image = symbol("mic.slash", color: nil)
            button.toolTip = "No microphone"
            return
        }

        let muted = AudioInput.isMuted(device)
        let inUse = AudioInput.isRunningSomewhere(device)

        if muted {
            button.image = symbol("mic.slash.fill", color: nil)
            button.toolTip = "Microphone muted"
        } else if inUse {
            button.image = symbol("mic.fill", color: .systemRed)
            button.toolTip = "Microphone in use: \(AudioInput.name(of: device))"
        } else {
            button.image = symbol("mic", color: nil)
            button.toolTip = "Microphone idle"
        }
    }

    private func symbol(_ name: String, color: NSColor?) -> NSImage? {
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: "Microphone") else { return nil }
        if let color {
            let configured = base.withSymbolConfiguration(.init(paletteColors: [color]))
            configured?.isTemplate = false
            return configured
        }
        base.isTemplate = true
        return base
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        guard let device = AudioInput.defaultInputDeviceID() else {
            let item = NSMenuItem(title: "No microphone", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
            addQuit(to: menu)
            return
        }

        let name = AudioInput.name(of: device)
        let muted = AudioInput.isMuted(device)
        let inUse = AudioInput.isRunningSomewhere(device)

        let header = NSMenuItem(title: name, action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let status = NSMenuItem(
            title: muted ? "Muted" : (inUse ? "In use" : "Idle"),
            action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        menu.addItem(.separator())

        let toggle = NSMenuItem(
            title: muted ? "Unmute microphone" : "Mute microphone",
            action: #selector(toggleMute), keyEquivalent: "m")
        toggle.target = self
        menu.addItem(toggle)

        addQuit(to: menu)
    }

    private func addQuit(to menu: NSMenu) {
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit micguard",
                                action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
    }

    @objc private func toggleMute() {
        guard let device = AudioInput.defaultInputDeviceID() else { return }
        AudioInput.setMuted(device, !AudioInput.isMuted(device))
        updateIcon()
    }
}
