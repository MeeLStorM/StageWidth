import CoreGraphics

struct PendingRestore {
    enum Decision { case wait, cancel, restore }
    let initial: CGRect
    let target: CGRect
    let area: CGRect

    func decide(_ frame: CGRect, area: CGRect, focused: Bool, dragging: Bool, pressed: Bool) -> Decision {
        guard self.area == area, frame.size == initial.size, !dragging else { return .cancel }
        // Mission Control temporarily aligns the shrunken window with its
        // old origin, even across the activation notification.
        if abs(frame.minX - target.minX) <= 1,
           abs(frame.minY - target.minY) <= 2 || abs(frame.minY - initial.minY) <= 2 {
            return .wait
        }
        guard abs(frame.midX - area.midX) <= 3,
              abs(frame.minY - initial.minY) <= 2 else { return .cancel }
        return focused && !pressed ? .restore : .wait
    }
}

struct WidthHistory {
    private var wideFrame: CGRect?
    private var previousArea: CGRect?
    var isWide: Bool { wideFrame != nil }

    mutating func observe(_ frame: CGRect, workArea: CGRect, transition: Bool, dragging: Bool) -> CGRect? {
        let oldFrame = wideFrame
        let sameScreen = previousArea == workArea
        previousArea = workArea

        // Any reduction, including a few points, revokes automatic restoration.
        // Consume a correction before writing AX attributes to avoid a resize loop.
        wideFrame = nil
        if abs(frame.minX - workArea.minX) < 1 && abs(frame.maxX - workArea.maxX) < 1 {
            wideFrame = frame
            return nil
        }
        guard let oldFrame, sameScreen, transition, !dragging,
              abs(frame.minY - oldFrame.minY) <= 2 || abs(frame.midY - workArea.midY) <= 2,
              abs(frame.height - oldFrame.height) <= 2,
              abs(frame.midX - workArea.midX) <= 3,
              (0.50...0.93).contains(frame.width / workArea.width) else { return nil }
        return oldFrame
    }
}
