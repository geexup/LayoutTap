import Foundation

/// A hold should only change the layout once. A quick second tap is intentional.
struct PressLatch {
    private var down = false

    mutating func press() -> Bool {
        guard !down else { return false }
        down = true
        return true
    }

    mutating func release() { down = false }
}

enum LayoutCycle {
    static func next(in ids: [String], current: String) -> String? {
        guard ids.count > 1, let index = ids.firstIndex(of: current) else { return nil }
        return ids[(index + 1) % ids.count]
    }
}
