// Opt-in integration check in a logged-in macOS session. No key events are
// sent or captured. This test changes the system layout and restores it.
import AppKit
import Carbon

@main
struct LayoutTests {
    static func run() -> Bool {
        let switcher = LayoutSwitcher()
        let expected = ["com.apple.keylayout.ABC": "a", "com.apple.keylayout.Russian": "ф"]
        guard NSApplication.shared.activationPolicy().rawValue >= 0,
              let original = switcher.current,
              Set(switcher.sources.map(\.id)) == Set(expected.keys) else {
            print("Requires an interactive session with ABC and Russian only.")
            return false
        }
        defer {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.4))
            if InputSource.currentID() != original.id { TISSelectInputSource(original.source) }
        }
        var times = [Double]()
        var matches = 0
        let interval = CommandLine.arguments.contains("--stress") ? 0.035 : 0.16
        var settled = 0
        var previous = original.id
        print("Interval", interval, "s")
        for index in 1...20 {
            guard let target = switcher.sources.first(where: { $0.id != previous }) else { return false }
            previous = target.id
            let time = DispatchTime.now().uptimeNanoseconds
            let status = switcher.advance()
            let elapsed = Double(DispatchTime.now().uptimeNanoseconds - time) / 1e6
            guard status == noErr else { print("FAIL  TIS status", status); return false }
            times.append(elapsed)
            if InputSource.currentID() == target.id && Mapping.characterForA() == expected[target.id] {
                matches += 1
            } else {
                print("Did not immediately see expected layout and key mapping on switch", index)
            }
            RunLoop.main.run(until: Date(timeIntervalSinceNow: interval))
            if InputSource.currentID() == target.id && Mapping.characterForA() == expected[target.id] { settled += 1 }
            else { print("Unexpected mapping after interval", index) }
        }
        times.sort()
        print("Correct at end of interval: \(settled)/\(times.count)")
        print("Immediately switched and mapped physical A as expected: \(matches)/\(times.count)")
        print(String(format: "advance() median %.2f ms, maximum %.2f ms", (times[9]+times[10])/2, times.last!))
        return matches == times.count && settled == times.count && InputSource.currentID() == original.id
    }

    static func main() {
        _ = NSApplication.shared
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
        let initial = InputSource.currentID()
        print("Initial", initial ?? "?")
        let passed = run()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        print("Restored:", initial != nil && InputSource.currentID() == initial)
        guard passed, InputSource.currentID() == initial else { exit(1) }
    }
}
