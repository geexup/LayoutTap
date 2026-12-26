import SwiftUI

struct SettingsPanel: View {
    @ObservedObject var model: Model
    @FocusState private var writing: Bool

    private var hint: String {
        if let message = model.issue { return message }
        if model.active {
            return tr("LayoutTap меняет раскладку при нажатии пробела. Счётчик ниже показывает, сколько раз сработала программа.",
                      "Switches as you press Space. The counter below shows how many times LayoutTap handled the shortcut.")
        }
        return tr("Пока LayoutTap включён, он заменяет системную команду для выбранных клавиш. Пауза вернёт её.",
                  "While active, LayoutTap replaces the shortcut’s usual action. Pause to restore it.")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text("LayoutTap").font(.system(size: 23, weight: .semibold))
                    HStack(spacing: 6) {
                        Circle().fill(model.active ? Color.green : Color.secondary).frame(width: 7, height: 7)
                        Text(model.active ? tr("Включено", "Active") : tr("На паузе", "Paused"))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Toggle(tr("Переключать раскладку", "Switch layouts"),
                       isOn: Binding(get: { model.active }, set: model.setActive))
                    .toggleStyle(.switch).labelsHidden().disabled(model.sources.count < 2)
                    .controlSize(.large)
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(tr("Сочетание клавиш", "Keyboard shortcut")).fontWeight(.medium)
                    Spacer()
                    Picker(tr("Сочетание клавиш", "Keyboard shortcut"),
                           selection: Binding(get: { model.shortcut }, set: model.choose)) {
                        ForEach(Shortcut.allCases, id: \.self) { shortcut in
                            Text(shortcut.title).tag(shortcut)
                        }
                    }.labelsHidden().frame(width: 145)
                }
                Text(hint).font(.callout).foregroundColor(model.issue == nil ? .secondary : .orange)
                    .fixedSize(horizontal: false, vertical: true).frame(minHeight: 34, alignment: .topLeading)
                Divider()
                if model.sources.count == 2 {
                    HStack(spacing: 12) {
                        badge(model.sources[0])
                        Image(systemName: "arrow.left.arrow.right").foregroundStyle(.secondary)
                        badge(model.sources[1])
                    }
                } else {
                    HStack {
                        Text(tr("Сейчас", "Current"))
                        Spacer()
                        if let current = model.current { badge(current) }
                    }
                }
            }
            .padding(16).background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.09)))

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(tr("Проверка первой буквы", "First-letter test")).font(.headline)
                    Spacer()
                    if model.active {
                        Text(tr("Срабатываний  \(model.handled)", "Handled  \(model.handled)"))
                            .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                Text(tr("Нажмите \(model.shortcut.title) и сразу начните печатать здесь.",
                        "Press \(model.shortcut.title) and start typing here immediately."))
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                HStack {
                    TextField(tr("Например, hello и привет", "Try typing in both languages"),
                              text: $model.practice).font(.system(size: 17)).textFieldStyle(.plain)
                        .focused($writing).disableAutocorrection(true)
                    Button {
                        model.practice = ""
                        writing = true
                    } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain).disabled(model.practice.isEmpty)
                        .help(tr("Очистить", "Clear"))
                }.padding(.horizontal, 12).frame(height: 44)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(writing ? Color.accentColor : Color.primary.opacity(0.16), lineWidth: writing ? 2 : 1))
            }
            Divider()
            HStack {
                Toggle(tr("Запускать при входе", "Launch at login"),
                       isOn: Binding(get: { model.login }, set: model.setLogin))
                    .toggleStyle(.checkbox)
                Spacer()
                Button(tr("Готово", "Done")) { NSApp.keyWindow?.close() }.keyboardShortcut(.defaultAction)
            }
            if let message = model.loginIssue {
                Text(message).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 24).padding(.bottom, 22).padding(.top, 8)
        .frame(width: 460).fixedSize(horizontal: false, vertical: true)
        .onAppear { writing = true }
        .onChange(of: model.active) { _ in writing = true }
    }

    private func badge(_ source: InputSource) -> some View {
        let selected = source.id == model.currentID
        return HStack(spacing: 8) {
            Text(source.badge).font(.system(size: 12, weight: .bold, design: .rounded))
                .frame(minWidth: 28).padding(.horizontal, 5).frame(height: 26)
                .foregroundColor(selected ? .white : .secondary)
                .background(selected ? Color.accentColor : Color.secondary.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 7))
            Text(source.name).lineLimit(1).fontWeight(selected ? .semibold : .regular)
                .foregroundColor(selected ? .primary : .secondary)
            Spacer(minLength: 0)
        }.frame(maxWidth: .infinity).help(source.name)
    }
}
