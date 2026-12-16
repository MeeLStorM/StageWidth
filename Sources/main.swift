import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let monitor = Monitor()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private var paused = false
    private var trusted = false
    private var selected: Window?
    private var displayedSymbol: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        item.button?.toolTip = "StageWidth"
        refreshAccess()
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.refreshAccess()
        }
        if !trusted { requestAccess() }
    }

    private func refreshAccess() {
        let allowed = AXIsProcessTrusted()
        if allowed != trusted {
            trusted = allowed
            if !paused && trusted { monitor.start() } else { monitor.stop() }
        }
        let symbol = !trusted ? "exclamationmark.triangle" : paused ? "pause.circle" : "arrow.left.and.right.square"
        guard symbol != displayedSymbol else { return }
        item.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "StageWidth")
        displayedSymbol = symbol
    }

    private func add(_ title: String, _ action: Selector? = nil, enabled: Bool = true) {
        let line = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        line.target = self
        line.isEnabled = action != nil && enabled
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshAccess()
        menu.removeAllItems()
        selected = trusted ? Window.focused() : nil
        add("StageWidth")
        if !trusted {
            add(NSLocalizedString("Accessibility permission required", comment: ""))
            add(NSLocalizedString("Open Accessibility Settings…", comment: ""), #selector(openSettings))
        } else {
            if paused {
                add(NSLocalizedString("Restoration paused", comment: ""))
            } else if !monitor.enabled {
                add(NSLocalizedString("Enable Stage Manager and Show Recent Apps", comment: ""))
            } else if monitor.failure {
                add(NSLocalizedString("Could not resize the last window", comment: ""))
            } else {
                add(String(format: NSLocalizedString("Restorations this session — %ld", comment: ""), monitor.restored))
            }
            menu.addItem(.separator())
            add(NSLocalizedString("Expand Current Window to Full Width", comment: ""), #selector(expand),
                enabled: !paused && monitor.enabled && selected?.usable == true)
            add(paused ? NSLocalizedString("Resume", comment: "") : NSLocalizedString("Pause", comment: ""), #selector(togglePause))
        }
        menu.addItem(.separator())
        add(NSLocalizedString("Launch at Login", comment: ""), #selector(toggleLogin))
        menu.items.last?.state = SMAppService.mainApp.status == .enabled ? .on : .off
        add(NSLocalizedString("Quit StageWidth", comment: ""), #selector(quit))
    }

    @objc private func expand() {
        guard let window = selected else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self, self.trusted, !self.paused else { return }
            self.monitor.expand(window)
            if self.monitor.failure { NSSound.beep() }
        }
    }

    @objc private func togglePause() {
        paused.toggle()
        if paused { monitor.stop() } else if trusted { monitor.start() }
        refreshAccess()
    }

    @objc private func toggleLogin() {
        do {
            let service = SMAppService.mainApp
            if service.status == .enabled {
                try service.unregister()
            } else if service.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            } else {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    @objc private func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quit() { NSApplication.shared.terminate(nil) }

    func applicationWillTerminate(_ notification: Notification) { monitor.stop() }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.run()
