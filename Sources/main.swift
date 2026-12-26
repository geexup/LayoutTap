import AppKit
import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private var model: Model!
    private var item: NSStatusItem!
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        model = Model()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.menu = NSMenu()
        item.menu?.delegate = self
        model.onStatusChange = { [weak self] in self?.updateStatus() }
        updateStatus()
        installEditMenu()
        if !model.active || CommandLine.arguments.contains("--settings") { showSettings() }
    }

    private func installEditMenu() {
        let bar = NSMenu()
        let main = NSMenu()
        let edit = NSMenu(title: tr("Правка", "Edit"))
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = main
        bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
        main.addItem(withTitle: tr("Закрыть окно", "Close Window"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(withTitle: tr("Завершить LayoutTap", "Quit LayoutTap"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        edit.addItem(withTitle: tr("Отменить", "Undo"), action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: tr("Вырезать", "Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: tr("Скопировать", "Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: tr("Вставить", "Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: tr("Выбрать всё", "Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        NSApp.mainMenu = bar
    }

    private func updateStatus() {
        let icon = model.active ? "arrow.left.arrow.right.square" : "pause.square"
        item.button?.image = NSImage(systemSymbolName: icon, accessibilityDescription: "LayoutTap")
        let detail = model.active ? (model.current?.name ?? model.shortcut.title) : tr("На паузе", "Paused")
        item.button?.toolTip = "LayoutTap · " + detail
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let summary = model.active ? model.shortcut.title : tr("На паузе", "Paused")
        menu.addItem(withTitle: "LayoutTap  ·  " + summary, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        let title = model.active ? tr("Поставить на паузу", "Pause") : tr("Включить", "Enable")
        menu.addItem(withTitle: title, action: #selector(toggle), keyEquivalent: "").target = self
        menu.addItem(withTitle: tr("Настройки и проверка…", "Settings and test…"),
                     action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: tr("Завершить LayoutTap", "Quit LayoutTap"),
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
    }

    @objc private func toggle() {
        model.setActive(!model.active)
        if model.issue != nil { showSettings() }
    }

    @objc func showSettings() {
        model.refreshLogin()
        if window == nil {
            let view = NSHostingController(rootView: SettingsPanel(model: model))
            view.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
            let panel = NSWindow(contentViewController: view)
            panel.title = "LayoutTap"
            panel.titleVisibility = .hidden
            panel.titlebarAppearsTransparent = true
            panel.styleMask = [.titled, .closable]
            panel.isMovableByWindowBackground = true
            panel.isReleasedWhenClosed = false
            panel.delegate = self
            panel.center()
            window = panel
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) { model?.refreshLogin() }
    func windowWillClose(_ notification: Notification) {
        model.practice = ""
        window = nil
    }
    func applicationWillTerminate(_ notification: Notification) { model?.stop() }
}

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
