import AppKit
import Carbon

enum Mapping {
    static func characterForA() -> String? {
        guard let layout = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(layout, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
        return withExtendedLifetime(data) {
            guard let pointer = CFDataGetBytePtr(data) else { return nil }
            let keyboard = UnsafeRawPointer(pointer).assumingMemoryBound(to: UCKeyboardLayout.self)
            var dead: UInt32 = 0, count = 0
            var buffer = [UniChar](repeating: 0, count: 8)
            let result = UCKeyTranslate(keyboard, UInt16(kVK_ANSI_A), UInt16(kUCKeyActionDown), 0,
                UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, buffer.count,
                &count, &buffer)
            guard result == noErr else { return nil }
            return String(utf16CodeUnits: buffer, count: count)
        }
    }
}
