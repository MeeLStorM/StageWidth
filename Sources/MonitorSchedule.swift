struct MonitorSchedule {
    private var nextRefresh = 0.0
    private var lastStack: [UInt]?
    private var settling = false

    // App activation, Space changes and AX notifications bypass this fallback.
    mutating func needsRefresh(at now: Double) -> Bool {
        guard now >= nextRefresh else { return false }
        nextRefresh = now + 1.8
        return true
    }

    mutating func needsGeometry(_ stack: [UInt]?, force: Bool) -> Bool {
        let changed = stack == nil || stack != lastStack
        let scan = force || changed || settling
        // On entry the overlay can appear before the windows are scaled.
        settling = changed
        lastStack = stack
        return scan
    }
}
