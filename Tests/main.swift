import Foundation
import CoreGraphics

let screen = CGRect(x: 0, y: 33, width: 1470, height: 865)
let narrow = CGRect(x: 221, y: 33, width: 1028, height: 865)
let small = CGRect(x: 150, y: 120, width: 800, height: 500)
var checks = 0

func expect(_ condition: Bool, _ label: String) {
    if !condition {
        print("FAIL: \(label)")
        exit(1)
    }
    checks += 1
}

func observe(_ frame: CGRect, change: Bool = false, drag: Bool = false,
             workArea: CGRect = screen, state: inout WidthHistory) -> CGRect? {
    state.observe(frame, workArea: workArea, transition: change, dragging: drag)
}

var a = WidthHistory()
var b = WidthHistory()
expect(observe(narrow, change: true, state: &a) == nil, "unknown window already centered")
expect(observe(screen, state: &a) == nil, "learn full width")
expect(observe(narrow, change: true, state: &a) == screen, "restore after Mission Control")
expect(observe(narrow, change: true, state: &a) == nil, "no retry loop")
expect(observe(screen, state: &a) == nil, "learn restored size")
expect(observe(narrow, change: true, state: &b) == nil, "other window not stretched")
expect(observe(small, drag: true, state: &a) == nil, "user shrank")
expect(observe(narrow, change: true, state: &a) == nil, "remember manual width")
_ = observe(screen, state: &a)
expect(observe(narrow, change: true, drag: true, state: &a) == nil, "drag wins during transition")
expect(observe(narrow, change: true, state: &a) == nil, "no post-drag snap")
_ = observe(screen, state: &a)
expect(observe(narrow, state: &a) == nil, "same geometry outside transition")
expect(observe(narrow, change: true, state: &a) == nil, "no delayed correction")
_ = observe(screen, state: &a)
expect(observe(small, change: true, state: &a) == nil, "height and position changed")
_ = observe(screen, state: &a)
expect(observe(narrow.offsetBy(dx: 65, dy: 0), change: true, state: &a) == nil, "not centered")
_ = observe(screen, state: &a)
expect(observe(screen.insetBy(dx: 4, dy: 0), state: &a) == nil, "slightly narrower by hand")
expect(observe(narrow, change: true, state: &a) == nil, "small manual change cancels eligibility")
let left = screen.offsetBy(dx: -1470, dy: -100)
let leftNarrow = narrow.offsetBy(dx: -1470, dy: -100)
_ = observe(screen, state: &a)
expect(observe(leftNarrow, change: true, workArea: left, state: &a) == nil, "changed monitor")
let short = CGRect(x: -1470, y: 10, width: 1470, height: 555)
_ = observe(short, workArea: left, state: &a)
expect(observe(short.insetBy(dx: 221, dy: 0), change: true, workArea: left, state: &a) == short, "preserve custom height")
let inset = CGRect(x: 0, y: 33, width: 1470, height: 857)
_ = observe(inset, state: &a)
expect(observe(CGRect(x: 221, y: 37, width: 1028, height: 857), change: true, state: &a) == inset,
       "four-point vertical recentering on exit")
// After Safari loses focus, the window moves to x=0 on the next overview,
// then settles back in the centre just after activation.
let tucked = narrow.offsetBy(dx: 0, dy: 1)
let temporary = CGRect(x: 0, y: 33, width: 1028, height: 865)
let pending = PendingRestore(initial: tucked, target: screen, area: screen)
func decision(_ frame: CGRect, _ focused: Bool, drag: Bool = false,
              area: CGRect = screen, pressed: Bool = false) -> PendingRestore.Decision {
    pending.decide(frame, area: area, focused: focused, dragging: drag, pressed: pressed)
}
expect(decision(tucked, false) == .wait, "keep background correction")
expect(decision(temporary, false) == .wait, "keep through second overview")
expect(decision(temporary, true) == .wait, "activation precedes centering")
expect(decision(tucked, true, pressed: true) == .wait, "selection click is not a drag")
expect(decision(narrow, true) == .restore, "restore after returning to Safari")
expect(decision(tucked, true, drag: true) == .cancel, "manual drag cancels")
expect(decision(tucked.insetBy(dx: 1, dy: 0), true) == .cancel, "manual width overrides pending")
expect(decision(tucked.insetBy(dx: 0, dy: 1), false) == .cancel, "manual height overrides pending")
expect(decision(tucked.offsetBy(dx: 25, dy: 0), true) == .cancel, "unrelated move cancels")
expect(decision(tucked, true, area: left) == .cancel, "screen change cancels pending")
var schedule = MonitorSchedule()
expect(schedule.needsRefresh(at: 0), "initial AX snapshot")
expect(!schedule.needsRefresh(at: 0.18), "skip steady-state AX polling")
expect(schedule.needsRefresh(at: 2), "fallback for missing AX events")

let stack: [UInt] = [3, 5, 6]
func scan(_ ids: [UInt]?, force: Bool = false) -> Bool {
    schedule.needsGeometry(ids, force: force)
}
expect(scan(stack), "first visible stack")
expect(scan(stack), "catch overview animation after IDs settle")
expect(!scan(stack), "skip repeated geometry queries")
expect(scan([5, 3, 6]), "react to window ordering changes")
expect(scan([5, 3, 6, 8]), "react to overlay")
expect(scan(nil), "fall back when IDs unavailable")
expect(scan(stack, force: true), "probe unchanged IDs during active transition")
expect(scan(stack, force: true), "continue until overview exits")
expect(scan(stack, force: true), "safety refresh if display geometry changes")
schedule = MonitorSchedule()
expect(schedule.needsRefresh(at: 0.1) && scan(stack), "reset after wake or display change")
print("\(checks) checks passed")
