// Measure when another running process sees the new physical key mapping.
// Restricted to ABC and Russian, just like LayoutTests. No keyboard events.
import AppKit
import Carbon

@main
struct ObserverTests {
    static func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
    static func sample() {
        var previous: String?
        for _ in 0..<6500 {
            autoreleasepool {
                let key = Mapping.characterForA()
                if previous != key {
                    print(now(), key ?? "-")
                    fflush(stdout)
                    previous = key
                }
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.001))
            }
        }
    }

    static func main() throws {
        _ = NSApplication.shared
        if CommandLine.arguments.contains("--sample") { sample(); return }
        let switcher = LayoutSwitcher()
        let expected = ["com.apple.keylayout.ABC": "a", "com.apple.keylayout.Russian": "ф"]
        guard NSApplication.shared.activationPolicy().rawValue >= 0,
              Set(switcher.sources.map(\.id)) == Set(expected.keys), let first = switcher.current
        else { print("Requires an interactive session with ABC and Russian only."); exit(1) }
        let observer = Process()
        let pipe = Pipe()
        observer.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        observer.arguments = ["--sample"]
        observer.standardOutput = pipe
        try observer.run()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        var stamps: [(UInt64, String)] = []
        let other = switcher.sources.first { $0.id != first.id }!
        for i in 0..<20 {
            let target = i % 2 == 0 ? other : first
            stamps.append((now(), expected[target.id]!))
            guard switcher.advance() == noErr else { break }
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.16))
        }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.4))
        if InputSource.currentID() != first.id { TISSelectInputSource(first.source) }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        observer.terminate()
        observer.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let events: [(UInt64,String)] = String(decoding: data, as: UTF8.self).split(separator: "\n").compactMap {
            let row = $0.split(separator: " ")
            guard row.count == 2, let timestamp = UInt64(row[0]) else { return nil }
            return (timestamp, String(row[1]))
        }
        var latencies = [Double]()
        for (start, letter) in stamps {
            let changes = events.filter { $0.0 >= start && $0.0 < start + 160_000_000 }
            guard changes.count == 1, let change = changes.first, change.1 == letter else { continue }
            latencies.append(Double(change.0 - start) / 1e6)
        }
        latencies.sort()
        print("Correct transitions in observer:", latencies.count, "/ 20")
        print("Observed latency in ms:", latencies.map { String(format: "%.2f", $0) }.joined(separator: " "))
        print("Restored:", InputSource.currentID() == first.id)
        if latencies.count != 20 || InputSource.currentID() != first.id { exit(1) }
    }
}
