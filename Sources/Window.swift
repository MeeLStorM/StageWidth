import AppKit
import ApplicationServices

private func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}

struct Window {
    let element: AXUIElement
    let pid: pid_t

    static func focused() -> Window? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.activationPolicy == .regular else { return nil }
        let root = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(root, 0.12)
        guard let value = attribute(root, kAXFocusedWindowAttribute),
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return Window(element: value as! AXUIElement, pid: app.processIdentifier)
    }

    var usable: Bool {
        attribute(element, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole &&
        attribute(element, "AXFullScreen") as? Bool != true &&
        attribute(element, kAXMinimizedAttribute) as? Bool == false &&
        attribute(element, kAXModalAttribute) as? Bool != true
    }

    var frame: CGRect? {
        guard let position = attribute(element, kAXPositionAttribute),
              let size = attribute(element, kAXSizeAttribute),
              CFGetTypeID(position) == AXValueGetTypeID(),
              CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var result = CGRect.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &result.origin),
              AXValueGetValue(size as! AXValue, .cgSize, &result.size),
              !result.isEmpty else { return nil }
        return result
    }

    static func area(for frame: CGRect) -> CGRect? {
        // AX starts at the top left of the primary display. AppKit starts at the bottom left.
        guard let primary = NSScreen.screens.first else { return nil }
        let areas = NSScreen.screens.map { screen -> CGRect in
            let rect = screen.visibleFrame
            return CGRect(x: rect.minX, y: primary.frame.maxY - rect.maxY,
                          width: rect.width, height: rect.height)
        }
        return areas.first { $0.contains(CGPoint(x: frame.midX, y: frame.midY)) }
    }

    private func move(to point: CGPoint) -> Bool {
        var p = point
        guard let value = AXValueCreate(.cgPoint, &p) else { return false }
        return AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value) == .success
    }

    func apply(_ target: CGRect, from initial: CGRect) -> Bool {
        guard usable, frame == initial, Window.focused()?.element == element,
              NSEvent.pressedMouseButtons == 0 else { return false }
        var size = target.size
        guard let value = AXValueCreate(.cgSize, &size), move(to: target.origin) else { return false }
        // Moving first avoids the OS clamping the width to the previous right margin.
        let result = AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
        if result != .success || frame?.width != target.width {
            if let now = frame, now.origin == target.origin, now.width == initial.width {
                _ = move(to: initial.origin)
            }
            return false
        }
        return frame?.minX == target.minX
    }
}
