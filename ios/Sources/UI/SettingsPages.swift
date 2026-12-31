//
//  SettingsPages.swift
//  JITerm
//
//  Разделы настроек.
//

import SwiftUI

// MARK: - Внешний вид

struct AppearancePage: View {
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefaults.fontSize
    @AppStorage(SettingsKey.fontName) private var fontName = TerminalFont.sfMono.rawValue
    @AppStorage(SettingsKey.theme) private var theme = SettingsDefaults.theme
    @AppStorage(SettingsKey.cursorStyle) private var cursorStyle = SettingsDefaults.cursorStyle
    @AppStorage(SettingsKey.scrollback) private var scrollback = SettingsDefaults.scrollback
    @AppStorage(SettingsKey.keepScreenOn) private var keepScreenOn = true

    private var font: UIFont {
        (TerminalFont(rawValue: fontName) ?? .sfMono).font(size: CGFloat(fontSize))
    }

    var body: some View {
        Form {
            Section {
                TerminalPreview(theme: TerminalTheme(rawValue: theme) ?? .tokyoNight, font: font)
                    .listRowInsets(EdgeInsets())
            }
            Section("Тема") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 14) {
                    ForEach(TerminalTheme.allCases) { item in
                        ThemeCard(theme: item, selected: item.rawValue == theme) { theme = item.rawValue }
                    }
                }
                .padding(.vertical, 8)
            }
            Section {
                Picker("Шрифт", selection: $fontName) {
                    ForEach(TerminalFont.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Stepper(value: $fontSize, in: 7...32, step: 1) {
                    LabeledContent("Размер", value: "\(Int(fontSize)) pt")
                }
                Picker("Курсор", selection: $cursorStyle) {
                    ForEach(CursorStyleOption.allCases) { Text($0.title).tag($0.rawValue) }
                }
            } footer: {
                Text("Размер меняется и щипком двумя пальцами прямо в терминале.")
            }
            Section {
                Picker("История прокрутки", selection: $scrollback) {
                    ForEach([500, 2000, 5000, 10000], id: \.self) { Text("\($0) строк").tag($0) }
                }
                Toggle("Не гасить экран", isOn: $keepScreenOn)
            }
        }
        .navigationTitle("Внешний вид")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ThemeCard: View {
    let theme: TerminalTheme
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 5) {
                    bar(theme.ansi[2], 34)
                    bar(theme.foreground, 52)
                    HStack(spacing: 4) {
                        bar(theme.ansi[4], 22)
                        bar(theme.ansi[1], 16)
                        bar(theme.ansi[3], 12)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
                .background(Color(theme.background), in: RoundedRectangle(cornerRadius: 10))
                .overlay {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.15),
                                      lineWidth: selected ? 3 : 1)
                }
                Text(theme.title)
                    .font(.footnote.weight(selected ? .semibold : .regular))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func bar(_ color: UIColor, _ width: CGFloat) -> some View {
        Capsule().fill(Color(color)).frame(width: width, height: 5)
    }
}

private struct TerminalPreview: View {
    let theme: TerminalTheme
    let font: UIFont

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            line([("root@jiterm", 10), (":", -1), ("~", 12), ("# ", -1), ("python3 hello.py", -1)])
            line([("Привет из Linux!", 2)])
            line([("drwxr-xr-x ", -1), ("shared", 12), ("  ", -1), ("main.py", 11)])
            line([("error: ", 9), ("файл не найден", 3)])
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(theme.background))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Пример терминала")
    }

    private func line(_ parts: [(String, Int)]) -> some View {
        parts.reduce(Text("")) { result, part in
            let color = part.1 < 0 ? theme.foreground : theme.ansi[part.1]
            return result + Text(part.0).foregroundColor(Color(color))
        }
        .font(Font(font as CTFont))
        .lineLimit(1)
    }
}

// MARK: - Клавиатура

struct KeyboardPage: View {
    @AppStorage(SettingsKey.keyBar) private var keyBarRaw = TerminalKey.defaultRaw
    @AppStorage(SettingsKey.optionAsMeta) private var optionAsMeta = true
    @AppStorage(SettingsKey.hapticBell) private var hapticBell = true

    private var keys: [TerminalKey] { TerminalKey.decode(keyBarRaw) }

    var body: some View {
        List {
            Section {
                Toggle("Option как Meta (Alt)", isOn: $optionAsMeta)
                Toggle("Вибрация на сигнал", isOn: $hapticBell)
            }
            Section {
                ForEach(keys) { key in
                    KeyRow(key: key)
                }
                .onMove { source, target in
                    var next = keys
                    next.move(fromOffsets: source, toOffset: target)
                    keyBarRaw = TerminalKey.encode(next)
                }
                .onDelete { offsets in
                    var next = keys
                    next.remove(atOffsets: offsets)
                    keyBarRaw = TerminalKey.encode(next)
                }
            } header: {
                Text("На панели")
            } footer: {
                Text("Панель над клавиатурой прокручивается вбок. Ctrl и Alt действуют на следующее нажатие, стрелки повторяются при удержании.")
            }
            Section("Можно добавить") {
                ForEach(TerminalKey.allCases.filter { !keys.contains($0) }) { key in
                    Button {
                        keyBarRaw = TerminalKey.encode(keys + [key])
                    } label: {
                        HStack {
                            KeyRow(key: key)
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.green)
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityLabel("Добавить: \(key.title)")
                }
            }
            Section {
                Button("Вернуть обычный набор") { keyBarRaw = TerminalKey.defaultRaw }
                    .disabled(keyBarRaw == TerminalKey.defaultRaw)
            }
        }
        // Режим правки сразу включён: видно, что клавиши можно двигать и убирать
        .environment(\.editMode, .constant(.active))
        .navigationTitle("Клавиатура")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct KeyRow: View {
    let key: TerminalKey

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let icon = key.icon {
                    Image(systemName: icon)
                } else {
                    Text(key.label)
                }
            }
            .font(.system(size: 14, weight: .medium, design: key.label.count == 1 ? .monospaced : .default))
            .frame(width: 46, height: 30)
            .background(Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 7))
            Text(key.title)
        }
        .foregroundStyle(Color.primary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(key.title)
    }
}

// MARK: - Система

struct SystemPage: View {
    let closeSettings: () -> Void

    @EnvironmentObject private var vm: VirtualMachine
    @AppStorage(SettingsKey.bootDistro) private var bootDistro = BootTarget.builtInID
    @State private var installed: [DistroInfo] = []
    @State private var toRemove: DistroInfo?
    @State private var errorText: String?

    var body: some View {
        Form {
            Section {
                Picker("Загружать", selection: $bootDistro) {
                    Text("Alpine Linux").tag(BootTarget.builtInID)
                    ForEach(installed) { Text($0.title).tag($0.id) }
                }
                if let current = vm.bootTarget {
                    LabeledContent("Сейчас запущен", value: current.title)
                }
                if let notice = vm.bootNotice {
                    Label(notice, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            } footer: {
                Text("Выбранная система загрузится при следующем запуске приложения.")
            }

            Section {
                ForEach(InstallableDistro.all) { distro in
                    if let info = installed.first(where: { $0.id == distro.id }) {
                        installedRow(info)
                    } else {
                        Button {
                            run("jiterm-install \(distro.id)")
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Установить \(distro.title)")
                                Text(distro.note)
                                    .font(.footnote)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                        .disabled(!canInstall)
                    }
                }
            } header: {
                Text("Другие системы")
            } footer: {
                Text(canInstall
                     ? "Ставятся рядом с Alpine, он не удаляется. Нужен интернет, ход установки виден в терминале."
                     : "Установка доступна, когда запущен Alpine.")
            }

            Section {
                Button("Обновить инструменты JITerm") { updateTools() }
                    .disabled(vm.state != .running)
            } footer: {
                Text("Новая версия приложения не меняет уже установленный Linux. Эта кнопка обновит в нём команды jiterm-desktop и jiterm-install и ускорит загрузку Alpine. Ваши файлы и пакеты останутся на месте.")
            }
        }
        .navigationTitle("Система")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { installed = DistroCatalog.installed() }
        .confirmationDialog("Удалить \(toRemove?.title ?? "")?",
                            isPresented: Binding(get: { toRemove != nil }, set: { if !$0 { toRemove = nil } }),
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                if let distro = toRemove { remove(distro) }
            }
        } message: {
            Text("Диск системы со всеми файлами будет удалён.")
        }
        .alert("Не получилось", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    private func installedRow(_ info: DistroInfo) -> some View {
        let running = vm.bootTarget?.id == info.id
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(info.title)
                Text(running ? "Сейчас запущена" : "Занимает \(formatBytes(DistroCatalog.usageBytes(for: info.id)))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Удалить", role: .destructive) { toRemove = info }
                .buttonStyle(.borderless)
                .disabled(running)
        }
    }

    /// Ставить новые системы умеет только встроенный Alpine.
    private var canInstall: Bool {
        vm.state == .running && (vm.bootTarget?.isBuiltIn ?? false)
    }

    /// Показать первую консоль и выполнить в ней команду.
    private func run(_ command: String) {
        let defaults = UserDefaults.standard
        var tabs = (defaults.string(forKey: "ui.openTabs") ?? "0").split(separator: ",").map(String.init)
        if !tabs.contains("0") { tabs.insert("0", at: 0) }
        defaults.set(tabs.joined(separator: ","), forKey: "ui.openTabs")
        defaults.set(0, forKey: "ui.selectedTab")
        defaults.set(false, forKey: "ui.showDesktop")
        vm.sessions[0].send(text: command + "\r")
        closeSettings()
    }

    private func updateTools() {
        do {
            try GuestStorage.exportTools()
            run("sh ~/shared/.jiterm/tools/usr/local/sbin/jiterm-update")
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func remove(_ distro: DistroInfo) {
        do {
            try DistroCatalog.remove(distro.id)
        } catch {
            errorText = error.localizedDescription
        }
        installed = DistroCatalog.installed()
        if !installed.contains(where: { $0.id == bootDistro }) {
            bootDistro = BootTarget.builtInID
        }
    }
}

// MARK: - Память и процессор

struct VMSettingsPage: View {
    @EnvironmentObject private var vm: VirtualMachine
    @AppStorage(SettingsKey.memoryMB) private var memoryMB = SettingsDefaults.memoryMB
    @AppStorage(SettingsKey.cpuCount) private var cpuCount = SettingsDefaults.cpuCount
    @AppStorage(SettingsKey.jitCacheMB) private var jitCacheMB = SettingsDefaults.jitCacheMB
    @AppStorage(SettingsKey.cpuModel) private var cpuModel = SettingsDefaults.cpuModel
    @AppStorage(SettingsKey.verboseBoot) private var verboseBoot = false
    @AppStorage(SettingsKey.autologin) private var autologin = true
    @AppStorage(SettingsKey.autostart) private var autostart = true
    @AppStorage(SettingsKey.extraKernelArgs) private var extraKernelArgs = ""

    private let cpuModels = [
        ("cortex-a76", "Cortex-A76 (рекомендуется)"),
        ("cortex-a72", "Cortex-A72 (ARMv8.0)"),
        ("neoverse-n1", "Neoverse N1"),
        ("max", "max (все функции, медленнее)"),
    ]

    static func memoryTitle(_ mb: Int) -> String {
        guard mb >= 1024 else { return "\(mb) МБ" }
        let gb = Double(mb) / 1024
        return (gb == gb.rounded() ? String(Int(gb)) : String(format: "%.1f", gb).replacingOccurrences(of: ".", with: ",")) + " ГБ"
    }

    var body: some View {
        Form {
            if vm.state.isActive {
                Section {
                    Label("Изменения подействуют после перезапуска приложения.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                Picker("Память", selection: $memoryMB) {
                    ForEach([512, 768, 1024, 1536, 2048, 3072, 4096], id: \.self) { Text(Self.memoryTitle($0)).tag($0) }
                }
                Stepper(value: $cpuCount, in: 1...4) {
                    LabeledContent("Ядра процессора", value: "\(cpuCount)")
                }
            } footer: {
                Text("На iPhone с 4 ГБ памяти больше 1–1,5 ГБ опасно: iOS может закрыть приложение. Сколько осталось до лимита, видно на экране «Состояние».")
            }
            Section("Запуск") {
                Toggle("Запускать при открытии", isOn: $autostart)
                Toggle("Входить как root без пароля", isOn: $autologin)
            }
            Section {
                Picker("Кэш JIT", selection: $jitCacheMB) {
                    ForEach([64, 128, 256, 512], id: \.self) { Text("\($0) МБ").tag($0) }
                }
                Picker("Модель процессора", selection: $cpuModel) {
                    ForEach(cpuModels, id: \.0) { Text($0.1).tag($0.0) }
                }
                Toggle("Подробный журнал загрузки", isOn: $verboseBoot)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Параметры ядра")
                    TextField("например: nokaslr", text: $extraKernelArgs)
                        .font(.callout.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Для опытных")
            }
        }
        .navigationTitle("Память и процессор")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Сеть

struct NetworkPage: View {
    @EnvironmentObject private var vm: VirtualMachine
    @AppStorage(SettingsKey.portForwards) private var portForwards = SettingsDefaults.portForwards
    @AppStorage(SettingsKey.lanAccess) private var lanAccess = false
    @State private var hostPort = ""
    @State private var guestPort = ""

    private var forwards: [PortForward] { PortForward.parse(portForwards) }

    private var newForward: PortForward? {
        guard let host = UInt16(hostPort), host > 0 else { return nil }
        guard let guest = guestPort.isEmpty ? host : UInt16(guestPort), guest > 0 else { return nil }
        guard !forwards.contains(where: { $0.host == host }) else { return nil }
        return PortForward(host: host, guest: guest)
    }

    var body: some View {
        Form {
            Section {
                ForEach(forwards, id: \.self) { forward in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "localhost:\(forward.host)")
                                .font(.body.monospaced())
                            Text(verbatim: "Порт \(forward.guest) в Linux")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        status(forward)
                    }
                }
                .onDelete { offsets in
                    var next = forwards
                    next.remove(atOffsets: offsets)
                    save(next)
                }
                HStack(spacing: 8) {
                    TextField("На iPhone", text: $hostPort)
                    Image(systemName: "arrow.right").foregroundStyle(.secondary)
                    TextField("В Linux", text: $guestPort)
                    Button("Добавить") {
                        guard let forward = newForward else { return }
                        save(forwards + [forward])
                        hostPort = ""
                        guestPort = ""
                    }
                    .buttonStyle(.borderless)
                    .disabled(newForward == nil)
                }
                .keyboardType(.numberPad)
            } header: {
                Text("Открытые порты")
            } footer: {
                Text("Сервер из Linux откроется в Safari по адресу http://localhost:8000. Изменения подействуют после перезапуска приложения, удаление — смахиванием влево.")
            }
            Section {
                Toggle("Доступ из локальной сети", isOn: $lanAccess)
            } footer: {
                Text("К открытым портам смогут подключаться другие устройства в вашей Wi‑Fi сети, например компьютер по SSH.")
            }
        }
        .navigationTitle("Сеть и порты")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func status(_ forward: PortForward) -> some View {
        if vm.activeForwards.contains(forward) {
            Text("Открыт").foregroundStyle(.green)
        } else if vm.skippedForwards.contains(forward) {
            Text("Порт занят").foregroundStyle(.orange)
        } else if vm.state.isActive {
            Text("После перезапуска").foregroundStyle(.secondary)
        }
    }

    private func save(_ list: [PortForward]) {
        portForwards = list.map { "\($0.host):\($0.guest)" }.joined(separator: ", ")
    }
}

// MARK: - Хранилище

struct StoragePage: View {
    @EnvironmentObject private var vm: VirtualMachine
    @AppStorage(SettingsKey.sharedFolder) private var sharedFolder = true
    @State private var confirmReset = false
    @State private var resetDone = false
    @State private var errorText: String?

    var body: some View {
        Form {
            Section {
                LabeledContent("Alpine занимает", value: formatBytes(GuestStorage.diskUsageBytes))
                if let info = GuestStorage.info {
                    LabeledContent("Наибольший размер", value: info.diskSize.replacingOccurrences(of: "G", with: " ГБ"))
                }
            }
            Section {
                Toggle("Общая папка", isOn: $sharedFolder)
            } footer: {
                Text("В Linux — ~/shared, на телефоне — «Файлы» → «На iPhone» → JITerm.")
            }
            Section {
                Button(resetDone ? "Alpine сбросится при запуске" : "Сбросить Alpine", role: .destructive) {
                    confirmReset = true
                }
                .disabled(resetDone)
                .confirmationDialog("Удалить все данные Alpine?", isPresented: $confirmReset, titleVisibility: .visible) {
                    Button("Сбросить", role: .destructive, action: reset)
                } message: {
                    Text("Установленные пакеты и файлы внутри Alpine будут удалены. Общая папка и другие системы останутся.")
                }
            } footer: {
                Text("Вернёт систему к исходному состоянию из приложения.")
            }
        }
        .navigationTitle("Хранилище")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Не получилось", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    private func reset() {
        do {
            if vm.state.isActive {
                // Диск используется — удалим его при следующем запуске по флагу
                UserDefaults.standard.set(true, forKey: GuestStorage.resetPendingKey)
                vm.powerOff()
            } else {
                try GuestStorage.resetDisk()
            }
            resetDone = true
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Фон

struct BackgroundPage: View {
    @AppStorage(SettingsKey.backgroundMode) private var backgroundMode = true

    var body: some View {
        Form {
            Section {
                Toggle("Работать в фоне", isOn: $backgroundMode)
                if backgroundMode && BackgroundKeeper.shared.authorizationDenied {
                    Button("Разрешить геолокацию в Настройках iOS") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
            } footer: {
                Text("Linux продолжит работать, когда вы откроете другое приложение или заблокируете экран. Для этого JITerm держит включённой геолокацию с минимальной точностью. Координаты не сохраняются и никуда не отправляются.")
            }
            Section {
                Label("Вверху экрана будет синий индикатор", systemImage: "location.fill")
                Label("Батарея расходуется быстрее", systemImage: "battery.50")
                Label("При нехватке памяти iOS всё равно может закрыть приложение", systemImage: "memorychip")
            } header: {
                Text("Что учесть")
            }
        }
        .navigationTitle("Работа в фоне")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Диагностика

struct DiagnosticsPage: View {
    @EnvironmentObject private var vm: VirtualMachine
    @State private var copied = false

    var body: some View {
        Form {
            Section {
                LabeledContent("JIT") {
                    Label(vm.jitEnabled ? "Включён" : "Выключен",
                          systemImage: vm.jitEnabled ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(vm.jitEnabled ? Color.green : Color.red)
                }
                if let duration = vm.bootDuration {
                    LabeledContent("Загрузка заняла", value: "\(Int(duration.rounded())) с")
                }
            }
            Section {
                NavigationLink("Журнал QEMU") { LogView() }
                if !vm.arguments.isEmpty {
                    Button(copied ? "Скопировано" : "Скопировать команду QEMU") {
                        UIPasteboard.general.string = "qemu-system-aarch64 " + vm.arguments.joined(separator: " ")
                        copied = true
                    }
                }
            }
        }
        .navigationTitle("Диагностика")
        .navigationBarTitleDisplayMode(.inline)
    }
}
