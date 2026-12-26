import AppKit
import Carbon
import ServiceManagement
import SwiftUI

private let russianUI = Locale.preferredLanguages.first?.hasPrefix("ru") == true
func tr(_ ru: String, _ en: String) -> String { russianUI ? ru : en }
extension Shortcut {
    var title: String { symbol + tr(" Пробел", " Space") }
}

final class Model: NSObject, ObservableObject {
    private let switcher = LayoutSwitcher()
    private let hotKey = SpaceHotKey()
    private let defaults = UserDefaults.standard
    @Published private(set) var shortcut: Shortcut
    @Published private(set) var active = false
    @Published private(set) var sources = [InputSource]()
    @Published private(set) var currentID: String?
    @Published private(set) var issue: String?
    @Published private(set) var login = false
    @Published private(set) var loginIssue: String?
    @Published var practice = ""
    @Published private(set) var handled = 0
    var onStatusChange: () -> Void = {}

    override init() {
        shortcut = Shortcut(rawValue: defaults.string(forKey: "shortcut") ?? "") ?? .command
        super.init()
        hotKey.onPress = { [weak self] in self?.advance() }
        let center = DistributedNotificationCenter.default()
        center.addObserver(self, selector: #selector(selected), name:
            Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
        center.addObserver(self, selector: #selector(reload), name:
            Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String), object: nil)
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(reload),
                                                            name: name, object: nil)
        }
        reload()
    }

    var current: InputSource? { sources.first { $0.id == currentID } }

    @objc func selected() {
        let id = InputSource.currentID()
        if currentID != id {
            currentID = id
            onStatusChange()
        }
    }

    @objc func reload() {
        hotKey.stop()
        switcher.reload()
        sources = switcher.sources
        selected()
        configure()
    }

    private func configure() {
        hotKey.stop()
        active = false
        handled = 0
        issue = nil
        defer { onStatusChange() }
        guard sources.count >= 2 else {
            issue = tr("Добавьте вторую раскладку в настройках клавиатуры.",
                       "Add a second input source in Keyboard settings.")
            return
        }
        guard defaults.bool(forKey: "enabled") else { return }
        let status = hotKey.start(shortcut)
        guard status == noErr else {
            issue = tr("Не удалось занять сочетание (\(status)). Выберите другое.",
                       "Shortcut unavailable (\(status)). Choose another.")
            defaults.set(false, forKey: "enabled")
            return
        }
        active = true
    }

    func setActive(_ enabled: Bool) {
        defaults.set(enabled, forKey: "enabled")
        configure()
    }

    func choose(_ newShortcut: Shortcut) {
        guard shortcut != newShortcut else { return }
        shortcut = newShortcut
        defaults.set(shortcut.rawValue, forKey: "shortcut")
        configure()
    }

    private func advance() {
        let status = switcher.advance()
        if status != noErr {
            // Defer unregistration until after this Carbon callback returns.
            DispatchQueue.main.async { [weak self] in
                self?.setActive(false)
                self?.issue = tr("macOS не сменила раскладку (\(status)). Включите ещё раз.",
                                 "macOS could not switch (\(status)). Try enabling again.")
            }
        } else {
            // Let the input system finish before refreshing any visible UI.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.active else { return }
                self.handled += 1
                self.selected()
            }
        }
    }

    func refreshLogin() {
        login = SMAppService.mainApp.status == .enabled
        loginIssue = SMAppService.mainApp.status == .requiresApproval
            ? tr("Разрешите LayoutTap в объектах входа macOS.", "Allow LayoutTap in Login Items.") : nil
    }

    func setLogin(_ enable: Bool) {
        do {
            if enable { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            refreshLogin()
        } catch {
            refreshLogin()
            loginIssue = error.localizedDescription
        }
    }

    func stop() { hotKey.stop() }
}
