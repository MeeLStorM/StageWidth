import AppKit
import ApplicationServices

private func windowEvent(_ observer: AXObserver, _ element: AXUIElement, _ event: CFString,
                         _ context: UnsafeMutableRawPointer?) {
    guard let context else { return }
    let monitor = Unmanaged<Monitor>.fromOpaque(context).takeUnretainedValue()
    monitor.changed(element, event: event as String)
}

final class Monitor {
    private struct Entry {
        let window: Window
        var history = WidthHistory()
        var pending: PendingRestore?
    }

    private var entries: [AXUIElement: Entry] = [:]
    private var observers: [pid_t: AXObserver] = [:]
    private var schedule = MonitorSchedule()
    private var refresh: Timer?
    private var fastCheck: Timer?
    private var transitionEnds: TimeInterval = 0
    private var active: Window?
    private var clock: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var dockPID: pid_t = 0
    private var screenFrames: [CGRect] = []
    private var running = false
    private var preferences = UserDefaults(suiteName: "com.apple.WindowManager")
    private(set) var restored = 0
    private(set) var failure = false
    var enabled: Bool {
        preferences?.bool(forKey: "GloballyEnabled") == true &&
        preferences?.bool(forKey: "AutoHide") != true
    }

    func start() {
        guard !running else { return }
        running = true
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(activated), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(spaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(terminated(_:)), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(reset), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        reset()
        refresh = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { [weak self] _ in self?.tick() }
    }

    func stop() {
        running = false
        refresh?.invalidate()
        fastCheck?.invalidate()
        fastCheck = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
        for pid in Array(observers.keys) { removeObserver(pid) }
        entries.removeAll()
        active = nil
        transitionEnds = 0
    }

    @objc private func reset() {
        schedule = MonitorSchedule()
        screenFrames = NSScreen.screens.map(\.frame)
        entries.removeAll()
        transitionEnds = 0
        dockPID = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier ?? 0
        activated()
    }

    @objc private func screensChanged() {
        if screenFrames != NSScreen.screens.map(\.frame) { reset() }
    }

    private func listen(_ pid: pid_t) {
        guard observers[pid] == nil else { return }
        var result: AXObserver?
        guard AXObserverCreate(pid, windowEvent, &result) == .success, let observer = result else { return }
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.12)
        for event in [kAXWindowResizedNotification, kAXWindowMovedNotification,
                      kAXFocusedWindowChangedNotification, kAXUIElementDestroyedNotification] {
            AXObserverAddNotification(observer, root, event as CFString, Unmanaged.passUnretained(self).toOpaque())
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        observers[pid] = observer
    }

    private func removeObserver(_ pid: pid_t) {
        if let observer = observers.removeValue(forKey: pid) {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
    }

    @objc private func terminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        let pid = app.processIdentifier
        entries = entries.filter { $0.value.window.pid != pid }
        removeObserver(pid)
        if dockPID == pid { dockPID = 0 }
    }

    @objc private func activated() {
        guard running else { return }
        let previous = active?.element
        active = Window.focused()
        if let active {
            listen(active.pid)
            // Centering may arrive after focus and after the overview is gone.
            if previous != active.element, entries[active.element]?.pending != nil { beginTransition() }
            inspect(active)
        }
    }

    @objc private func spaceChanged() {
        guard running else { return }
        beginTransition()
        activated()
    }

    func changed(_ element: AXUIElement, event: String) {
        guard running else { return }
        if event == kAXUIElementDestroyedNotification {
            entries.removeValue(forKey: element)
            if active?.element == element { active = nil }
        } else if event == kAXFocusedWindowChangedNotification {
            activated()
        } else if let tracked = entries[element] {
            inspect(tracked.window)
        } else if active?.element == element, let active {
            inspect(active)
        }
    }

    private func missionControlVisible() -> Bool {
        if dockPID == 0 {
            dockPID = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier ?? 0
        }
        // Only use Dock layer and geometry. No window titles or screen capture.
        guard dockPID != 0, let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                                 kCGNullWindowID) as? [[String: Any]] else { return false }
        let overlay = rows.contains { row in
            guard row[kCGWindowOwnerPID as String] as? Int32 == dockPID,
                  row[kCGWindowLayer as String] as? Int == 20,
                  let bounds = row[kCGWindowBounds as String] as? [String: Any],
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { return false }
            return NSScreen.screens.contains { $0.frame.size == frame.size }
        }
        guard overlay else { return false }
        // The Dock can leave a full-screen overlay behind. Also require an
        // overview of several scaled windows inside the same display.
        var counts: [CGRect: Int] = [:]
        for row in rows {
            guard row[kCGWindowLayer as String] as? Int == 0,
                  let bounds = row[kCGWindowBounds as String] as? [String: Any],
                  let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary),
                  frame.width > 90, frame.height > 55,
                  let area = Window.area(for: frame),
                  area.insetBy(dx: 4, dy: 4).contains(frame),
                  frame.width < area.width * 0.94 else { continue }
            counts[area, default: 0] += 1
            if counts[area, default: 0] >= 2 { return true }
        }
        return false
    }

    private func visibleWindowIDs() -> [UInt]? {
        guard let ids = SWCopyWindowIDs() else { return nil }
        return (0..<CFArrayGetCount(ids)).map { UInt(bitPattern: CFArrayGetValueAtIndex(ids, $0)) }
    }

    private func tick() {
        let now = clock
        let refreshDue = schedule.needsRefresh(at: now)
        guard refreshDue || !entries.isEmpty else { return }
        guard enabled else {
            if !entries.isEmpty { entries.removeAll() }
            transitionEnds = 0
            return
        }
        // Keep the original 180 ms detection cadence. Fetch the expensive
        // descriptions only on change, during transitions or as a fallback.
        if !entries.isEmpty,
           schedule.needsGeometry(visibleWindowIDs(), force: refreshDue || now < transitionEnds),
           missionControlVisible() {
            beginTransition()
        }
        if refreshDue && fastCheck == nil { activated() }
    }

    private func beginTransition() {
        transitionEnds = clock + 0.55
        guard fastCheck == nil else { return }
        // Safari can send its AX resize notification after the animation has ended.
        fastCheck = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { [weak self] timer in
            guard let self, self.clock < self.transitionEnds else {
                timer.invalidate()
                self?.fastCheck = nil
                return
            }
            if let active = self.active { self.inspect(active) }
        }
    }

    private func inspect(_ window: Window) {
        let id = window.element
        guard running, enabled, window.usable, let frame = window.frame, let area = Window.area(for: frame) else {
            entries.removeValue(forKey: id)
            return
        }
        var entry = entries[id] ?? Entry(window: window)
        let mouseDown = NSEvent.pressedMouseButtons != 0
        let dragging = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .leftMouseDragged) < 0.25
        if entry.pending == nil {
            let transition = clock < transitionEnds
            if let target = entry.history.observe(frame, workArea: area, transition: transition, dragging: dragging) {
                entry.pending = PendingRestore(initial: frame, target: target, area: area)
            }
        }
        guard let pending = entry.pending else {
            entries[id] = entry.history.isWide ? entry : nil
            return
        }
        // Never bring a background stage forward. Restore only when its own window is selected.
        let focused = active?.element == id && Window.focused()?.element == id
        switch pending.decide(frame, area: area, focused: focused, dragging: dragging, pressed: mouseDown) {
        case .cancel:
            entries.removeValue(forKey: id)
            remember(window)
            return
        case .wait:
            entries[id] = entry
            return
        case .restore:
            break
        }
        entries.removeValue(forKey: id)
        failure = !window.apply(pending.target, from: frame)
        if !failure {
            restored += 1
            remember(window)
        }
    }

    private func remember(_ window: Window) {
        guard let frame = window.frame, let area = Window.area(for: frame) else { return }
        var entry = Entry(window: window)
        _ = entry.history.observe(frame, workArea: area, transition: false, dragging: false)
        entries[window.element] = entry.history.isWide ? entry : nil
    }

    func expand(_ window: Window) {
        guard running, enabled, let frame = window.frame, let area = Window.area(for: frame) else { return }
        let wide = CGRect(x: area.minX, y: frame.minY, width: area.width, height: frame.height)
        failure = !window.apply(wide, from: frame)
        if !failure { remember(window) }
    }
}
