//
//  SettingsView.swift
//  JITerm
//
//  Главный список настроек. Сами разделы — в SettingsPages.swift.
//

import SwiftUI

struct SettingsView: View {
    private enum Page: Hashable {
        case appearance, keyboard, snippets, system, vm, network, storage, background, diagnostics, about
    }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var vm: VirtualMachine

    @AppStorage(SettingsKey.theme) private var theme = SettingsDefaults.theme
    @AppStorage(SettingsKey.bootDistro) private var bootDistro = BootTarget.builtInID
    @AppStorage(SettingsKey.memoryMB) private var memoryMB = SettingsDefaults.memoryMB
    @AppStorage(SettingsKey.backgroundMode) private var backgroundMode = true
    @State private var path: [Page] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section { statusHeader }
                Section {
                    row(.appearance, "Внешний вид", "paintbrush.fill", .purple, TerminalTheme(rawValue: theme)?.title ?? "")
                    row(.keyboard, "Клавиатура", "keyboard.fill", .gray)
                    row(.snippets, "Быстрые команды", "text.append", .indigo)
                }
                Section {
                    row(.system, "Система", "shippingbox.fill", .orange, DistroCatalog.title(for: bootDistro))
                    row(.vm, "Память и процессор", "cpu.fill", .blue, VMSettingsPage.memoryTitle(memoryMB))
                    row(.network, "Сеть и порты", "network", .teal)
                    row(.storage, "Хранилище", "internaldrive.fill", .brown)
                    row(.background, "Работа в фоне", "location.fill", .green, backgroundMode ? "Вкл." : "Выкл.")
                }
                Section {
                    row(.diagnostics, "Диагностика", "stethoscope", .red)
                    row(.about, "О программе", "info", .gray)
                }
            }
            .navigationTitle("Настройки")
            .navigationDestination(for: Page.self, destination: destination)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .onAppear {
            if DemoMode.current == .appearance { path = [.appearance] }
            if DemoMode.current == .keyboard { path = [.keyboard] }
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 14) {
            Image(systemName: "terminal.fill")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(AppColor.action, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.bootTarget?.title ?? DistroCatalog.title(for: bootDistro))
                    .font(.headline)
                HStack(spacing: 6) {
                    Circle().fill(vm.state.color).frame(width: 8, height: 8)
                    Text(vm.state.title)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func row(_ page: Page, _ title: String, _ icon: String, _ color: Color, _ value: String = "") -> some View {
        NavigationLink(value: page) {
            SettingsRow(title: title, icon: icon, color: color, value: value)
        }
    }

    @ViewBuilder private func destination(_ page: Page) -> some View {
        switch page {
        case .appearance: AppearancePage()
        case .keyboard: KeyboardPage()
        case .snippets: SnippetsView(onRun: nil)
        case .system: SystemPage(closeSettings: { dismiss() })
        case .vm: VMSettingsPage()
        case .network: NetworkPage()
        case .storage: StoragePage()
        case .background: BackgroundPage()
        case .diagnostics: DiagnosticsPage()
        case .about: AboutView()
        }
    }
}
