import AppKit
import Carbon

enum Shortcut: String, CaseIterable {
    case command, control, option

    var symbol: String {
        switch self {
        case .command: return "⌘"
        case .control: return "⌃"
        case .option: return "⌥"
        }
    }

    var modifier: UInt32 {
        switch self {
        case .command: return UInt32(cmdKey)
        case .control: return UInt32(controlKey)
        case .option: return UInt32(optionKey)
        }
    }
}

final class SpaceHotKey {
    private var handler: EventHandlerRef?
    private var key: EventHotKeyRef?
    private var latch = PressLatch()
    private var id = EventHotKeyID(signature: 0x4C795470, id: 0) // LyTp
    var onPress: () -> Void = {}

    // Carbon delivers these events on the application thread. Do not enqueue
    // the switch behind UI work or wait for the user to release the shortcut.
    func start(_ shortcut: Shortcut) -> OSStatus {
        stop()
        var events = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            let owner = Unmanaged<SpaceHotKey>.fromOpaque(context).takeUnretainedValue()
            return owner.handle(event)
        }, events.count, &events, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return status }
        id.id &+= 1
        let result = RegisterEventHotKey(UInt32(kVK_Space), shortcut.modifier, id,
                                          GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &key)
        if result != noErr { stop() }
        return result
    }

    func handle(_ event: EventRef) -> OSStatus {
        var received = EventHotKeyID()
        let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &received)
        guard status == noErr, received.signature == id.signature, received.id == id.id else {
            return OSStatus(eventNotHandledErr)
        }
        if GetEventKind(event) == UInt32(kEventHotKeyReleased) {
            latch.release()
        } else if latch.press() {
            onPress()
        }
        return noErr
    }

    func stop() {
        if let key { UnregisterEventHotKey(key) }
        if let handler { RemoveEventHandler(handler) }
        key = nil
        handler = nil
        latch.release()
    }

    deinit { stop() }
}

struct InputSource: Identifiable {
    let source: TISInputSource
    let id: String
    let name: String
    let badge: String

    private static func property(_ source: TISInputSource, _ key: CFString) -> AnyObject? {
        guard let value = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue()
    }

    static func currentID() -> String? {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return property(source, kTISPropertyInputSourceID) as? String
    }

    static func enabled() -> [InputSource] {
        guard let list = TISCreateInputSourceList(nil, false)?.takeRetainedValue() else { return [] }
        var seen = Set<String>()
        var items: [InputSource] = []
        for object in list as NSArray {
            let item = object as! TISInputSource
            guard property(item, kTISPropertyInputSourceCategory) as? String == kTISCategoryKeyboardInputSource as String,
                  property(item, kTISPropertyInputSourceIsEnabled) as? Bool == true,
                  property(item, kTISPropertyInputSourceIsSelectCapable) as? Bool == true,
                  let id = property(item, kTISPropertyInputSourceID) as? String,
                  seen.insert(id).inserted else { continue }
            let name = property(item, kTISPropertyLocalizedName) as? String ?? id
            let language = (property(item, kTISPropertyInputSourceLanguages) as? [String])?.first
            let badge = (language?.split(separator: "-").first.map(String.init) ?? String(name.prefix(2))).uppercased()
            items.append(InputSource(source: item, id: id, name: name, badge: badge))
        }
        return items
    }
}

final class LayoutSwitcher {
    private(set) var sources = [InputSource]()
    private var ids = [String]()

    init() { reload() }

    func reload() {
        sources = InputSource.enabled()
        ids = sources.map(\.id)
    }

    var current: InputSource? {
        let id = InputSource.currentID()
        return sources.first { $0.id == id }
    }

    // Always use the actual OS selection. Other apps or the input menu may
    // have changed it without the notification reaching this process yet.
    @discardableResult
    func advance() -> OSStatus {
        guard let id = InputSource.currentID(),
              let targetID = LayoutCycle.next(in: ids, current: id),
              let target = sources.first(where: { $0.id == targetID }) else { return OSStatus(paramErr) }
        return TISSelectInputSource(target.source)
    }
}
