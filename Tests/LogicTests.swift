import Foundation

@main
struct LogicTests {
    static func main() {
        var key = PressLatch()
        precondition(key.press())
        for _ in 0..<100 { precondition(!key.press()) }
        key.release()
        key.release()
        for _ in 0..<1000 {
            precondition(key.press())
            key.release()
        }
        precondition(LayoutCycle.next(in: [], current: "en") == nil)
        precondition(LayoutCycle.next(in: ["en"], current: "en") == nil)
        precondition(LayoutCycle.next(in: ["en", "ru"], current: "unknown") == nil)
        precondition(LayoutCycle.next(in: ["en", "ru"], current: "en") == "ru")
        precondition(LayoutCycle.next(in: ["en", "ru"], current: "ru") == "en")
        precondition(LayoutCycle.next(in: ["de", "ru", "fr"], current: "ru") == "fr")
        precondition(LayoutCycle.next(in: ["de", "ru", "fr"], current: "fr") == "de")
        print("PASS  Hold, release, quick taps, missing sources, two- and three-source cycles")
    }
}
