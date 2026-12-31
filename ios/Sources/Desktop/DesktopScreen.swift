//
//  DesktopScreen.swift
//  JITerm
//
//  Вкладка «Экран»: рабочий стол Linux (XFCE/LXQt/Openbox/i3 через VNC)
//  и панель клавиш. Пока рабочий стол не запущен — выбор окружения.
//

import SwiftUI

struct DesktopScreen: View {
    @EnvironmentObject private var vm: VirtualMachine
    @ObservedObject var model: DesktopModel
    @Binding var fullScreen: Bool
    /// Отправить команду во вкладку терминала и переключиться на неё.
    var runInTerminal: (String) -> Void

    @AppStorage(SettingsKey.desktopGeometry) private var geometry = SettingsDefaults.desktopGeometry
    @AppStorage(SettingsKey.desktopTrackpad) private var trackpad = false
    @AppStorage(SettingsKey.desktopFPS) private var fps = SettingsDefaults.desktopFPS

    private struct DesktopOption: Identifiable {
        let id: String
        let title: String
        let note: String
        let icon: String
    }

    private let environments = [
        DesktopOption(id: "openbox", title: "Openbox", note: "Лёгкий: окна, панель, файлы", icon: "macwindow"),
        DesktopOption(id: "i3", title: "i3", note: "Самый быстрый, для клавиатуры", icon: "rectangle.split.2x1"),
        DesktopOption(id: "xfce", title: "XFCE", note: "Привычный рабочий стол, медленнее", icon: "menubar.dock.rectangle"),
        DesktopOption(id: "lxqt", title: "LXQt", note: "Рабочий стол на Qt, медленнее", icon: "square.grid.2x2"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                DesktopHostView(model: model)
                if !model.isConnected {
                    launcher
                }
            }
            if model.isConnected {
                keyBar
            }
        }
        .background(Color.black)
        .foregroundStyle(Color.primary)
        .onAppear {
            model.connect(port: vm.vncPort)
            model.setVisible(true)
        }
        .onDisappear { model.setVisible(false) }
        .onChange(of: vm.vncPort) { port in model.connect(port: port) }
        .onChange(of: model.isConnected) { connected in
            if !connected { fullScreen = false }
        }
    }

    // MARK: - Выбор окружения

    private var launcher: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Рабочий стол")
                        .font(.title.bold())
                    Text(statusText)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 0) {
                    ForEach(environments) { item in
                        environmentRow(item)
                        if item.id != environments.last?.id {
                            Divider().padding(.leading, 60)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                HStack {
                    Text("Размер экрана")
                    Spacer()
                    Picker("Размер экрана", selection: $geometry) {
                        ForEach(Self.geometries, id: \.value) { Text($0.title).tag($0.value) }
                    }
                    .labelsHidden()
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

                Text("Первый запуск скачивает пакеты: 5–20 минут, ход виден в терминале. Потом рабочий стол откроется здесь сам.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func environmentRow(_ item: DesktopOption) -> some View {
        Button {
            runInTerminal("jiterm-desktop \(item.id) \(geometry)")
        } label: {
            HStack(spacing: 14) {
                Image(systemName: item.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.body.weight(.semibold))
                    Text(item.note).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "play.fill")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!vm.state.isActive)
        .opacity(vm.state.isActive ? 1 : 0.4)
    }

    /// Готовые размеры + подогнанные под этот iPhone (без чёрных полей).
    static let geometries: [(title: String, value: String)] = {
        let bounds = UIScreen.main.bounds
        let long = max(bounds.width, bounds.height), short = min(bounds.width, bounds.height)
        let bar: CGFloat = 48
        func size(_ width: CGFloat, _ height: CGFloat) -> String {
            // Кратно 8 — так удобнее X-серверу
            "\(Int(width) / 8 * 8)x\(Int(height) / 8 * 8)"
        }
        let landscape = size(1344, 1344 * (short - bar) / long)
        let portrait = size(720, 720 * (long - 150) / short)
        return [
            ("1280×720", "1280x720"),
            ("1024×576, крупнее", "1024x576"),
            ("1600×900, мельче", "1600x900"),
            ("Под этот экран, лёжа", landscape),
            ("Под этот экран, стоя", portrait),
            ("720×1280, стоя", "720x1280"),
        ]
    }()

    private var statusText: String {
        switch model.state {
        case .failed(let message): return message
        case .connected: return ""
        default:
            return vm.state.isActive
                ? "Выберите окружение. Чем легче, тем быстрее оно работает."
                : "Сначала запустите Linux."
        }
    }

    // MARK: - Панель клавиш

    private var keyBar: some View {
        HStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    barButton(systemImage: "keyboard", label: "Клавиатура") { model.view?.toggleKeyboard() }
                    toggle("Ctrl", $model.ctrl)
                    toggle("Alt", $model.alt)
                    toggle("Shift", $model.shift)
                    toggle("❖", $model.superKey, label: "Super")
                    barButton("Esc") { model.tap(Keysym.escape) }
                    barButton("Tab") { model.tap(Keysym.tab) }
                    barButton(systemImage: "arrow.left", label: "Влево") { model.tap(Keysym.left) }
                    barButton(systemImage: "arrow.up", label: "Вверх") { model.tap(Keysym.up) }
                    barButton(systemImage: "arrow.down", label: "Вниз") { model.tap(Keysym.down) }
                    barButton(systemImage: "arrow.right", label: "Вправо") { model.tap(Keysym.right) }
                    barButton(systemImage: "doc.on.clipboard", label: "Вставить") {
                        if let text = UIPasteboard.general.string { model.type(text) }
                    }
                    Menu {
                        ForEach(1...12, id: \.self) { n in
                            Button("F\(n)") { model.tap(Keysym.function(n)) }
                        }
                        Button("Delete") { model.tap(Keysym.delete) }
                        Button("Home") { model.tap(Keysym.home) }
                        Button("End") { model.tap(Keysym.end) }
                    } label: {
                        Text("F1–12").modifier(BarKey(active: false))
                    }
                }
                .padding(.leading, 8)
            }
            barButton(systemImage: fullScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                      label: fullScreen ? "Выйти из полного экрана" : "На весь экран") {
                withAnimation(.easeInOut(duration: 0.2)) { fullScreen.toggle() }
            }
            Menu {
                Picker("Управление", selection: $trackpad) {
                    Label("Касание", systemImage: "hand.tap").tag(false)
                    Label("Трекпад", systemImage: "rectangle.and.hand.point.up.left").tag(true)
                }
                Picker("Частота кадров", selection: $fps) {
                    Text("15 кадров/с — экономнее").tag(15)
                    Text("30 кадров/с").tag(30)
                }
                Section {
                    Button { model.scroll(up: true) } label: { Label("Прокрутить вверх", systemImage: "chevron.up.2") }
                    Button { model.scroll(up: false) } label: { Label("Прокрутить вниз", systemImage: "chevron.down.2") }
                }
                Button(role: .destructive) {
                    runInTerminal("jiterm-desktop stop")
                } label: {
                    Label("Остановить рабочий стол", systemImage: "stop.fill")
                }
            } label: {
                Image(systemName: "ellipsis").modifier(BarKey(active: false))
            }
            .accessibilityLabel("Настройки рабочего стола")
            .padding(.trailing, 8)
        }
        .frame(height: 48)
        .background(Color(.secondarySystemBackground))
    }

    private struct BarKey: ViewModifier {
        let active: Bool

        func body(content: Content) -> some View {
            content
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(active ? Color.white : Color.primary)
                .padding(.horizontal, 10)
                .frame(minWidth: 42, minHeight: 36)
                .background(active ? AppColor.action : Color.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }
    }

    private func barButton(_ title: String = "", systemImage: String? = nil, label: String? = nil,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let systemImage {
                    Image(systemName: systemImage)
                } else {
                    Text(title)
                }
            }
            .modifier(BarKey(active: false))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label ?? title)
    }

    private func toggle(_ title: String, _ binding: Binding<Bool>, label: String? = nil) -> some View {
        Button {
            binding.wrappedValue.toggle()
        } label: {
            Text(title).modifier(BarKey(active: binding.wrappedValue))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label ?? title)
        .accessibilityAddTraits(binding.wrappedValue ? .isSelected : [])
    }
}
