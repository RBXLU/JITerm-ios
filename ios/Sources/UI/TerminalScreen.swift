//
//  TerminalScreen.swift
//  JITerm
//
//  Главный экран: вкладки, терминал, меню действий и статус загрузки.
//

import SwiftUI

struct TerminalScreen: View {
    /// Что открыто поверх терминала. Одно значение вместо набора флагов:
    /// два листа одновременно SwiftUI показать не может.
    private enum Sheet: String, Identifiable {
        case settings, log, snippets, monitor
        var id: String { rawValue }
    }

    @EnvironmentObject private var vm: VirtualMachine
    @EnvironmentObject private var appearance: AppearanceController

    @AppStorage("ui.openTabs") private var openTabsRaw = "0"
    @AppStorage("ui.selectedTab") private var selectedTab = 0
    @AppStorage("ui.showDesktop") private var showDesktop = false

    @StateObject private var search = TerminalSearch()
    @State private var sheet: Sheet?
    @State private var sharedFile: SharedFile?
    @State private var searching = false
    @State private var desktopFullScreen = false
    @State private var focusToken = 0
    @State private var confirmPowerOff = false
    @State private var renamingTab: Int?
    @State private var tabName = ""

    private var openTabs: [Int] {
        let ids = openTabsRaw.split(separator: ",").compactMap { Int($0) }.filter { $0 >= 0 && $0 < vm.sessions.count }
        return ids.isEmpty ? [0] : Array(Set(ids)).sorted()
    }

    /// Терминал получает фокус, только когда поверх него ничего не открыто.
    private var terminalActive: Bool {
        guard sheet == nil, sharedFile == nil, renamingTab == nil,
              !confirmPowerOff, !showDesktop, !searching else { return false }
        switch vm.state {
        case .stopped, .failed: return false
        default: return true
        }
    }

    private var currentSession: TerminalSession {
        let id = openTabs.contains(selectedTab) ? selectedTab : openTabs[0]
        return vm.sessions[id]
    }

    private var hidesTopBar: Bool { showDesktop && desktopFullScreen }

    var body: some View {
        VStack(spacing: 0) {
            if !hidesTopBar {
                if searching && !showDesktop {
                    TerminalSearchBar(search: search, session: currentSession) { endSearch() }
                } else {
                    topBar
                }
                Divider().opacity(0.6)
            }
            ZStack(alignment: .top) {
                TerminalHostView(session: currentSession,
                                 background: appearance.theme.background,
                                 focusToken: focusToken,
                                 isActive: terminalActive)
                    .ignoresSafeArea(.keyboard)
                if showDesktop {
                    DesktopScreen(model: DesktopModel.shared,
                                  fullScreen: $desktopFullScreen,
                                  runInTerminal: runInTerminal)
                }
                if vm.state == .booting {
                    BootBanner()
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .foregroundStyle(Color(appearance.theme.foreground))
        .background(Color(appearance.theme.background).ignoresSafeArea())
        .background { keyboardShortcuts }
        .statusBarHidden(hidesTopBar)
        .overlay { stoppedOverlay }
        .animation(.easeInOut(duration: 0.25), value: vm.state)
        .sheet(item: $sheet, content: sheetContent)
        .sheet(item: $sharedFile) { ShareSheet(url: $0.url) }
        .onAppear(perform: showDemoScreen)
        .onChange(of: vm.state) { state in
            if case .stopped = state { DesktopModel.shared.disconnect() }
            if case .failed = state { DesktopModel.shared.disconnect() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .jitermShowSnippets)) { _ in
            sheet = .snippets
        }
        .confirmationDialog("Выключить Linux?", isPresented: $confirmPowerOff, titleVisibility: .visible) {
            Button("Выключить", role: .destructive) { vm.powerOff() }
        } message: {
            Text("Чтобы запустить его снова, нужно будет перезапустить приложение.")
        }
        .alert("Название вкладки", isPresented: Binding(get: { renamingTab != nil }, set: { if !$0 { renamingTab = nil } })) {
            TextField("Например: сервер", text: $tabName)
            Button("Сохранить") {
                if let id = renamingTab {
                    vm.sessions[id].customTitle = tabName.trimmingCharacters(in: .whitespaces)
                }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Оставьте пустым, чтобы вернуть обычное название.")
        }
    }

    @ViewBuilder private func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .settings:
            SettingsView()
        case .log:
            NavigationStack { LogView() }
        case .snippets:
            NavigationStack { SnippetsView(onRun: runSnippet) }
                .presentationDetents([.medium, .large])
        case .monitor:
            NavigationStack { MonitorView() }
                .presentationDetents([.medium, .large])
        }
    }

    private func showDemoScreen() {
        switch DemoMode.current {
        case .settings, .appearance, .keyboard: sheet = .settings
        case .snippets: sheet = .snippets
        case .monitor: sheet = .monitor
        case .search: searching = true
        default: break
        }
    }

    // MARK: - Верхняя панель

    private var topBar: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(openTabs, id: \.self) { id in
                        TabChip(session: vm.sessions[id],
                                selected: !showDesktop && id == currentSession.id,
                                closable: openTabs.count > 1,
                                onSelect: { select(id) },
                                onRename: {
                                    tabName = vm.sessions[id].customTitle
                                    renamingTab = id
                                },
                                onClose: { closeTab(id) })
                    }
                    DesktopChip(selected: showDesktop) {
                        endSearch()
                        showDesktop = true
                    }
                    if openTabs.count < vm.sessions.count {
                        Button(action: addTab) {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .medium))
                                .frame(width: 40, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Новая вкладка")
                    }
                }
                .padding(.leading, 10)
            }
            Button { sheet = .monitor } label: {
                Circle()
                    .fill(vm.state.color)
                    .frame(width: 10, height: 10)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Состояние: \(vm.state.title)")
            Button { sheet = .snippets } label: {
                Image(systemName: "text.append")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Быстрые команды")
            actionsMenu
        }
        .padding(.trailing, 4)
        .frame(height: 48)
        .buttonStyle(.plain)
    }

    private var actionsMenu: some View {
        Menu {
            Section {
                Button { beginSearch() } label: { Label("Найти в терминале", systemImage: "magnifyingglass") }
                Button { currentSession.paste() } label: { Label("Вставить", systemImage: "doc.on.clipboard") }
                Button { shareOutput() } label: { Label("Поделиться выводом", systemImage: "square.and.arrow.up") }
                Button { currentSession.send(bytes: [0x0c]) } label: { Label("Очистить экран", systemImage: "eraser") }
            }
            Section {
                Button { appearance.adjustFontSize(by: 1) } label: { Label("Крупнее", systemImage: "textformat.size.larger") }
                Button { appearance.adjustFontSize(by: -1) } label: { Label("Мельче", systemImage: "textformat.size.smaller") }
                Button { vm.syncGuest() } label: { Label("Подогнать размер окна", systemImage: "arrow.up.left.and.arrow.down.right") }
            }
            Section {
                Menu {
                    Button { vm.reboot() } label: { Label("Перезагрузить", systemImage: "arrow.clockwise") }
                    Button(role: .destructive) { confirmPowerOff = true } label: { Label("Выключить", systemImage: "power") }
                    Section("Если Linux завис") {
                        Button { vm.hardReset() } label: { Label("Аппаратный сброс", systemImage: "bolt.trianglebadge.exclamationmark") }
                        Button(role: .destructive) { vm.forceQuit() } label: { Label("Остановить сразу", systemImage: "stop.fill") }
                    }
                } label: {
                    Label("Питание", systemImage: "power")
                }
                Button { sheet = .log } label: { Label("Журнал QEMU", systemImage: "doc.text.magnifyingglass") }
                Button { sheet = .settings } label: { Label("Настройки", systemImage: "gearshape") }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 20))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Действия")
    }

    /// Сочетания для внешней клавиатуры (видны при удержании ⌘).
    private var keyboardShortcuts: some View {
        Group {
            Button("Новая вкладка", action: addTab).keyboardShortcut("t")
            Button("Закрыть вкладку") { closeTab(currentSession.id) }.keyboardShortcut("w")
            Button("Найти", action: beginSearch).keyboardShortcut("f")
            Button("Очистить экран") { currentSession.send(bytes: [0x0c]) }.keyboardShortcut("k")
            Button("Крупнее") { appearance.adjustFontSize(by: 1) }.keyboardShortcut("+")
            Button("Мельче") { appearance.adjustFontSize(by: -1) }.keyboardShortcut("-")
            Button("Настройки") { sheet = .settings }.keyboardShortcut(",")
            ForEach(openTabs, id: \.self) { id in
                Button("Вкладка \(id + 1)") { select(id) }
                    .keyboardShortcut(KeyEquivalent(Character(String(id + 1))))
            }
        }
        .opacity(0)
        .accessibilityHidden(true)
    }

    // MARK: - Оверлей «выключено»

    @ViewBuilder private var stoppedOverlay: some View {
        switch vm.state {
        case .stopped(let message):
            StoppedCard(failed: false, message: message, onLog: { sheet = .log }, onSettings: { sheet = .settings })
        case .failed(let message):
            StoppedCard(failed: true, message: message, onLog: { sheet = .log }, onSettings: { sheet = .settings })
        default:
            EmptyView()
        }
    }

    // MARK: - Действия

    private func beginSearch() {
        showDesktop = false
        searching = true
    }

    private func endSearch() {
        guard searching else { return }
        searching = false
        focusToken += 1
    }

    private func shareOutput() {
        sharedFile = (try? currentSession.exportOutput()).map(SharedFile.init(url:))
    }

    private func runSnippet(_ snippet: Snippet) {
        showDesktop = false
        currentSession.send(text: snippet.terminalText)
        focusToken += 1
    }

    private func select(_ id: Int) {
        selectedTab = id
        showDesktop = false
        focusToken += 1
    }

    /// Команда из вкладки «Экран»: выполнить в первой консоли и показать её.
    private func runInTerminal(_ command: String) {
        let id = openTabs[0]
        vm.sessions[id].send(text: command + "\r")
        select(id)
    }

    private func addTab() {
        guard let next = (0..<vm.sessions.count).first(where: { !openTabs.contains($0) }) else { return }
        openTabsRaw = (openTabs + [next]).map(String.init).joined(separator: ",")
        select(next)
        if vm.state == .running { vm.sessions[next].wake() }
    }

    private func closeTab(_ id: Int) {
        let remaining = openTabs.filter { $0 != id }
        guard !remaining.isEmpty else { return }
        openTabsRaw = remaining.map(String.init).joined(separator: ",")
        if selectedTab == id {
            select(remaining.last ?? 0)
        }
    }
}

// MARK: - Компоненты

private struct ChipBackground: ViewModifier {
    let selected: Bool

    func body(content: Content) -> some View {
        content
            .font(.subheadline.weight(selected ? .semibold : .regular))
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(selected ? Color.accentColor.opacity(0.3) : Color.primary.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 10))
            // Высота касания 44 pt при видимой высоте 34
            .frame(height: 44)
            .contentShape(Rectangle())
            .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct TabChip: View {
    @ObservedObject var session: TerminalSession
    let selected: Bool
    let closable: Bool
    let onSelect: () -> Void
    let onRename: () -> Void
    let onClose: () -> Void

    var body: some View {
        Text(session.displayTitle)
            .lineLimit(1)
            .frame(maxWidth: 150)
            .fixedSize()
            .modifier(ChipBackground(selected: selected))
            .onTapGesture(perform: onSelect)
            .contextMenu {
                Button(action: onRename) { Label("Переименовать", systemImage: "pencil") }
                if closable {
                    Button(role: .destructive, action: onClose) { Label("Закрыть вкладку", systemImage: "xmark") }
                }
            }
            .accessibilityHint("Удерживайте, чтобы переименовать или закрыть")
    }
}

private struct DesktopChip: View {
    @ObservedObject private var model = DesktopModel.shared
    let selected: Bool
    let onSelect: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "display")
                .font(.system(size: 13, weight: .medium))
            Text("Экран")
            if model.isConnected {
                Circle().fill(Color.green).frame(width: 6, height: 6)
            }
        }
        .fixedSize()
        .modifier(ChipBackground(selected: selected))
        .onTapGesture(perform: onSelect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.isConnected ? "Рабочий стол, запущен" : "Рабочий стол")
    }
}

private struct StoppedCard: View {
    let failed: Bool
    let message: String
    let onLog: () -> Void
    let onSettings: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: failed ? "exclamationmark.triangle.fill" : "power")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(failed ? Color.red : Color.secondary)
                    .accessibilityHidden(true)
                Text(failed ? "Linux не запустился" : "Linux выключен")
                    .font(.title2.bold())
                ScrollView {
                    Text(message)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(failed ? .leading : .center)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: 220)
                .fixedSize(horizontal: false, vertical: true)
                Button("Закрыть приложение") { exit(0) }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
                HStack(spacing: 12) {
                    Button("Журнал", action: onLog)
                    Button("Настройки", action: onSettings)
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .foregroundStyle(Color.primary)
            .padding(20)
            .frame(maxWidth: 400)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
            .padding(20)
        }
    }
}

private struct BootBanner: View {
    @EnvironmentObject private var vm: VirtualMachine

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let elapsed = context.date.timeIntervalSince(vm.bootStartedAt ?? context.date)
            let expected = vm.expectedBootDuration
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Linux загружается").font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(Int(max(0, elapsed))) с")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if expected > 1 {
                    // Оценка по прошлой загрузке; до конца полосу не доводим
                    ProgressView(value: min(0.96, max(0, elapsed / expected)))
                } else {
                    ProgressView(value: nil as Double?).progressViewStyle(.linear)
                }
                Text(expected > 1 ? "Прошлая загрузка заняла \(Int(expected.rounded())) с" : "Первый запуск дольше обычного")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(Color.primary)
            .padding(14)
            .frame(maxWidth: 320)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 16)
        }
    }
}
