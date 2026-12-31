//
//  KeyBar.swift
//  JITerm
//
//  Панель клавиш над клавиатурой iOS. Состав и порядок клавиш задаёт
//  пользователь («Настройки → Клавиатура»). Ctrl и Alt «залипают» на одно
//  нажатие, стрелки повторяются при удержании.
//

import SwiftTerm
import SwiftUI
import UIKit

enum TerminalKey: String, CaseIterable, Identifiable {
    case esc, ctrl, alt, tab
    case left, down, up, right
    case home, end, pageUp, pageDown, delete
    case ctrlC, ctrlD, ctrlZ, ctrlR, ctrlL
    case pipe, slash, backslash, dash, underscore, tilde, dollar, ampersand, star
    case equals, quote, doubleQuote, backtick, colon, semicolon, less, greater, hash
    case parenOpen, parenClose, bracketOpen, bracketClose, braceOpen, braceClose
    case f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12
    case paste, mouse

    var id: String { rawValue }

    static let defaults: [TerminalKey] = [
        .esc, .ctrl, .alt, .tab, .left, .down, .up, .right,
        .pipe, .slash, .dash, .tilde, .underscore, .dollar, .ctrlC, .paste,
        .home, .end, .pageUp, .pageDown, .mouse,
    ]
    static var defaultRaw: String { encode(defaults) }

    static func encode(_ keys: [TerminalKey]) -> String {
        keys.map(\.rawValue).joined(separator: ",")
    }

    static func decode(_ raw: String) -> [TerminalKey] {
        raw.split(separator: ",").compactMap { TerminalKey(rawValue: String($0)) }
    }

    /// Надпись на клавише.
    var label: String {
        switch self {
        case .esc: return "esc"
        case .ctrl: return "ctrl"
        case .alt: return "alt"
        case .tab: return "tab"
        case .home: return "home"
        case .end: return "end"
        case .pageUp: return "pgup"
        case .pageDown: return "pgdn"
        case .delete: return "del"
        case .ctrlC: return "^C"
        case .ctrlD: return "^D"
        case .ctrlZ: return "^Z"
        case .ctrlR: return "^R"
        case .ctrlL: return "^L"
        case .left, .down, .up, .right, .paste, .mouse: return ""
        default: return symbol ?? rawValue.uppercased()
        }
    }

    var icon: String? {
        switch self {
        case .left: return "arrow.left"
        case .down: return "arrow.down"
        case .up: return "arrow.up"
        case .right: return "arrow.right"
        case .paste: return "doc.on.clipboard"
        case .mouse: return "hand.draw"
        default: return nil
        }
    }

    /// Пояснение в редакторе и для VoiceOver.
    var title: String {
        switch self {
        case .esc: return "Escape"
        case .ctrl: return "Control"
        case .alt: return "Alt (Meta)"
        case .tab: return "Tab"
        case .left: return "Стрелка влево"
        case .down: return "Стрелка вниз"
        case .up: return "Стрелка вверх"
        case .right: return "Стрелка вправо"
        case .home: return "В начало строки"
        case .end: return "В конец строки"
        case .pageUp: return "Страница вверх"
        case .pageDown: return "Страница вниз"
        case .delete: return "Удалить символ справа"
        case .ctrlC: return "Прервать программу"
        case .ctrlD: return "Конец ввода, выход"
        case .ctrlZ: return "Приостановить программу"
        case .ctrlR: return "Поиск по истории команд"
        case .ctrlL: return "Очистить экран"
        case .paste: return "Вставить"
        case .mouse: return "Касания управляют программой (мышь)"
        case .pipe: return "Вертикальная черта"
        case .slash: return "Косая черта"
        case .backslash: return "Обратная косая черта"
        case .dash: return "Дефис"
        case .underscore: return "Подчёркивание"
        case .tilde: return "Тильда"
        case .dollar: return "Доллар"
        case .ampersand: return "Амперсанд"
        case .star: return "Звёздочка"
        case .equals: return "Равно"
        case .quote: return "Апостроф"
        case .doubleQuote: return "Кавычка"
        case .backtick: return "Обратный апостроф"
        case .colon: return "Двоеточие"
        case .semicolon: return "Точка с запятой"
        case .less: return "Меньше"
        case .greater: return "Больше"
        case .hash: return "Решётка"
        case .parenOpen: return "Открывающая скобка"
        case .parenClose: return "Закрывающая скобка"
        case .bracketOpen: return "Открывающая квадратная скобка"
        case .bracketClose: return "Закрывающая квадратная скобка"
        case .braceOpen: return "Открывающая фигурная скобка"
        case .braceClose: return "Закрывающая фигурная скобка"
        default: return "Функциональная клавиша \(rawValue.uppercased())"
        }
    }

    /// Символ, который просто печатается.
    var symbol: String? {
        switch self {
        case .pipe: return "|"
        case .slash: return "/"
        case .backslash: return "\\"
        case .dash: return "-"
        case .underscore: return "_"
        case .tilde: return "~"
        case .dollar: return "$"
        case .ampersand: return "&"
        case .star: return "*"
        case .equals: return "="
        case .quote: return "'"
        case .doubleQuote: return "\""
        case .backtick: return "`"
        case .colon: return ":"
        case .semicolon: return ";"
        case .less: return "<"
        case .greater: return ">"
        case .hash: return "#"
        case .parenOpen: return "("
        case .parenClose: return ")"
        case .bracketOpen: return "["
        case .bracketClose: return "]"
        case .braceOpen: return "{"
        case .braceClose: return "}"
        default: return nil
        }
    }

    var repeats: Bool {
        switch self {
        case .left, .right, .up, .down, .delete, .pageUp, .pageDown: return true
        default: return false
        }
    }

    /// Байты клавиши с учётом зажатых Ctrl/Alt и режима курсорных клавиш.
    func bytes(applicationCursor: Bool, ctrl: Bool, alt: Bool) -> [UInt8]? {
        let modifier = 1 + (alt ? 2 : 0) + (ctrl ? 4 : 0)
        func csi(_ final: String) -> [UInt8] {
            if modifier > 1 { return Array("\u{1b}[1;\(modifier)\(final)".utf8) }
            return Array(((applicationCursor ? "\u{1b}O" : "\u{1b}[") + final).utf8)
        }
        func tilde(_ code: Int) -> [UInt8] {
            Array((modifier > 1 ? "\u{1b}[\(code);\(modifier)~" : "\u{1b}[\(code)~").utf8)
        }
        func ss3(_ final: String) -> [UInt8] {
            Array((modifier > 1 ? "\u{1b}[1;\(modifier)\(final)" : "\u{1b}O\(final)").utf8)
        }
        switch self {
        case .esc: return [0x1b]
        case .tab: return alt ? [0x1b, 0x09] : [0x09]
        case .up: return csi("A")
        case .down: return csi("B")
        case .right: return csi("C")
        case .left: return csi("D")
        case .home: return csi("H")
        case .end: return csi("F")
        case .pageUp: return tilde(5)
        case .pageDown: return tilde(6)
        case .delete: return tilde(3)
        case .ctrlC: return [0x03]
        case .ctrlD: return [0x04]
        case .ctrlZ: return [0x1a]
        case .ctrlR: return [0x12]
        case .ctrlL: return [0x0c]
        case .f1: return ss3("P")
        case .f2: return ss3("Q")
        case .f3: return ss3("R")
        case .f4: return ss3("S")
        case .f5: return tilde(15)
        case .f6: return tilde(17)
        case .f7: return tilde(18)
        case .f8: return tilde(19)
        case .f9: return tilde(20)
        case .f10: return tilde(21)
        case .f11: return tilde(23)
        case .f12: return tilde(24)
        default: return nil
        }
    }
}

extension Notification.Name {
    /// Открыть список быстрых команд (кнопка на панели клавиш).
    static let jitermShowSnippets = Notification.Name("jiterm.showSnippets")
}

/// Прокрутку можно начать прямо с клавиши: касание кнопки при этом отменяется.
private final class KeyScrollView: UIScrollView {
    override func touchesShouldCancel(in view: UIView) -> Bool { true }
}

final class KeyBar: UIInputView, UIInputViewAudioFeedback {
    private static let barHeight: CGFloat = 48

    private weak var session: TerminalSession?
    private let scroll = KeyScrollView()
    private let stack = UIStackView()
    private let fixed = UIStackView()
    private var buttons: [TerminalKey: UIButton] = [:]
    private var repeatTimer: Timer?
    /// Удержанная клавиша уже сработала — отпускание не должно нажать её ещё раз.
    private var didRepeat = false
    private var isLight = false
    private var signature = ""

    init(session: TerminalSession) {
        self.session = session
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: Self.barHeight), inputViewStyle: .keyboard)
        allowsSelfSizing = true
        autoresizingMask = [.flexibleWidth, .flexibleHeight]

        scroll.showsHorizontalScrollIndicator = false
        scroll.alwaysBounceHorizontal = true
        scroll.delaysContentTouches = false
        for view in [scroll, stack, fixed] { view.translatesAutoresizingMaskIntoConstraints = false }
        for view in [stack, fixed] {
            view.axis = .horizontal
            view.spacing = 6
            view.alignment = .fill
        }
        addSubview(scroll)
        addSubview(fixed)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor),
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor),
            scroll.heightAnchor.constraint(equalToConstant: Self.barHeight),
            scroll.trailingAnchor.constraint(equalTo: fixed.leadingAnchor, constant: -6),
            fixed.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -6),
            fixed.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 5),
            fixed.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -5),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 5),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -5),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor, constant: -10),
        ])

        for name in [Notification.Name.terminalViewControlModifierReset, .terminalViewMetaModifierReset] {
            NotificationCenter.default.addObserver(self, selector: #selector(modifiersChanged), name: name, object: nil)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: Self.barHeight) }

    var enableInputClicksWhenVisible: Bool { true }

    /// Перестраивает панель, если изменились клавиши или тема.
    func reload(keys: [TerminalKey], isLight: Bool) {
        let next = TerminalKey.encode(keys) + "|\(isLight)"
        guard next != signature else { return }
        signature = next
        self.isLight = isLight
        for view in stack.arrangedSubviews + fixed.arrangedSubviews { view.removeFromSuperview() }
        buttons = [:]
        for key in keys {
            let button = makeButton(label: key.label, icon: key.icon, title: key.title)
            // Срабатывает при отпускании: начатая с клавиши прокрутка не отправит, например, ^C
            button.addAction(UIAction { [weak self] _ in self?.released(key) }, for: .touchUpInside)
            if key.repeats {
                button.addAction(UIAction { [weak self] _ in self?.startRepeating(key) }, for: .touchDown)
                button.addAction(UIAction { [weak self] _ in self?.stopRepeating() },
                                 for: [.touchUpOutside, .touchCancel])
            }
            buttons[key] = button
            stack.addArrangedSubview(button)
        }
        let snippets = makeButton(label: "", icon: "text.append", title: "Быстрые команды")
        snippets.addAction(UIAction { _ in
            NotificationCenter.default.post(name: .jitermShowSnippets, object: nil)
        }, for: .touchUpInside)
        let hide = makeButton(label: "", icon: "keyboard.chevron.compact.down", title: "Скрыть клавиатуру")
        hide.addAction(UIAction { [weak self] _ in
            _ = self?.session?.terminalView.resignFirstResponder()
        }, for: .touchUpInside)
        fixed.addArrangedSubview(snippets)
        fixed.addArrangedSubview(hide)
        updateToggles()
    }

    // MARK: - Нажатия

    private func released(_ key: TerminalKey) {
        let alreadySent = didRepeat
        stopRepeating()
        guard let session, !alreadySent else { return }
        UIDevice.current.playInputClick()
        let terminal = session.terminalView
        switch key {
        case .ctrl: terminal.controlModifier.toggle()
        case .alt: terminal.metaModifier.toggle()
        case .mouse: terminal.allowMouseReporting.toggle()
        case .paste: session.paste()
        default: session.press(key)
        }
        updateToggles()
    }

    private func startRepeating(_ key: TerminalKey) {
        stopRepeating()
        let timer = Timer(fire: Date().addingTimeInterval(0.4), interval: 0.08, repeats: true) { [weak self] _ in
            self?.didRepeat = true
            self?.session?.press(key)
        }
        RunLoop.main.add(timer, forMode: .common)
        repeatTimer = timer
    }

    private func stopRepeating() {
        repeatTimer?.invalidate()
        repeatTimer = nil
        didRepeat = false
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopRepeating() }
    }

    @objc private func modifiersChanged() { updateToggles() }

    // MARK: - Вид

    private func updateToggles() {
        guard let terminal = session?.terminalView else { return }
        setHighlighted(.ctrl, terminal.controlModifier)
        setHighlighted(.alt, terminal.metaModifier)
        setHighlighted(.mouse, terminal.allowMouseReporting)
    }

    private func setHighlighted(_ key: TerminalKey, _ on: Bool) {
        guard let button = buttons[key] else { return }
        button.configuration?.background.backgroundColor = on ? UIColor(AppColor.action) : keyColor
        button.configuration?.baseForegroundColor = on ? .white : .label
        button.accessibilityTraits = on ? [.button, .selected] : [.button]
    }

    private var keyColor: UIColor {
        isLight ? UIColor.white : UIColor(white: 1, alpha: 0.18)
    }

    private func makeButton(label: String, icon: String?, title: String) -> UIButton {
        var config = UIButton.Configuration.plain()
        config.background.backgroundColor = keyColor
        config.background.cornerRadius = 7
        config.baseForegroundColor = .label
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 9, bottom: 0, trailing: 9)
        if let icon {
            config.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .medium))
        } else {
            var text = AttributedString(label)
            text.uiKit.font = label.count > 1
                ? UIFont.systemFont(ofSize: 14, weight: .medium)
                : UIFont.monospacedSystemFont(ofSize: 17, weight: .medium)
            config.attributedTitle = text
        }
        let button = UIButton(configuration: config)
        button.accessibilityLabel = title
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 38).isActive = true
        return button
    }
}
