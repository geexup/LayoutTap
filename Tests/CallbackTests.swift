// In-process handler tests only. These events never reach macOS or the keyboard.

import AppKit
import Carbon

@main
struct CallbackTests {
    static func main() {
        let target = SpaceHotKey()
        var received = 0
        target.onPress = { received += 1 }
        func invoke(_ kind: Int, _ number: UInt32 = 0) -> OSStatus {
            var event: EventRef?
            let status = CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kind), 0,
                            EventAttributes(kEventAttributeNone), &event)
            guard status == noErr, let event else { return status }
            defer { ReleaseEvent(event) }
            var key = EventHotKeyID(signature: 0x4C795470, id: number)
            precondition(SetEventParameter(event, EventParamName(kEventParamDirectObject),
                 EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &key) == noErr)
            return target.handle(event)
        }
        precondition(invoke(kEventHotKeyPressed, 11) == eventNotHandledErr)
        precondition(received == 0)
        for expected in 1...100 {
            precondition(invoke(kEventHotKeyPressed) == noErr)
            precondition(invoke(kEventHotKeyPressed) == noErr)
            precondition(received == expected)
            precondition(invoke(kEventHotKeyReleased) == noErr)
        }
        print("PASS  Carbon event decoding and 100 press/repeat/release cycles, no system dispatch")
    }
}
