//
//  JITWaitView.swift
//  JITerm
//
//  Экран «нужен JIT». Приложение каждую секунду проверяет флаг CS_DEBUGGED
//  и само запускает Linux, как только JIT станет доступен.
//

import SwiftUI

struct JITWaitView: View {
    @EnvironmentObject private var vm: VirtualMachine
    @State private var showSettings = false
    @State private var stikError = false
    @State private var showOther = false

    private var bundleID: String { Bundle.main.bundleIdentifier ?? "com.rbxlu.jiterm" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(.orange)
                        .frame(width: 60, height: 60)
                        .background(Color.orange.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityHidden(true)
                    Text("Включите JIT")
                        .font(.largeTitle.bold())
                        .padding(.top, 6)
                    Text("Без него iOS не разрешает запускать Linux. Включать нужно при каждом запуске приложения, дальше всё загрузится само.")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 18) {
                    step(1, "Включите LocalDevVPN", "И подключите телефон к Wi‑Fi.")
                    step(2, "Нажмите кнопку ниже", "Откроется StikDebug с нужным скриптом «legacy».")
                    step(3, "Вернитесь в JITerm", "Linux начнёт загружаться автоматически.")
                }

                if stikError {
                    Label("StikDebug не найден. Установите его через iloader или SideStore либо выберите другой способ.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                DisclosureGroup("Другие способы и сведения", isExpanded: $showOther) {
                    VStack(alignment: .leading, spacing: 14) {
                        method("StikDebug вручную",
                               "Выберите JITerm в списке и назначьте ему скрипт «legacy» (как для UTM). Нужен pairing-файл.")
                        method("SideJITServer или JitStreamer с компьютера",
                               "pipx install SideJITServer, затем SideJITServer --pair и включите JIT для \(bundleID).")
                        method("Xcode на Mac", "Запустите приложение с подключённым отладчиком.")
                        Divider()
                        LabeledContent("Bundle ID", value: bundleID)
                        LabeledContent("PID", value: String(ProcessInfo.processInfo.processIdentifier))
                        Button("Проверить JIT сейчас") { vm.recheckJIT() }
                            .frame(minHeight: 44)
                    }
                    .font(.callout)
                    .textSelection(.enabled)
                    .padding(.top, 14)
                }
                .tint(.secondary)
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(20)
            .padding(.top, 12)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) { actions }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ProgressView()
                Text("Жду включения JIT…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Button {
                openStikDebug()
            } label: {
                Label("Включить через StikDebug", systemImage: "bolt.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Настройки") { showSettings = true }
                .frame(minHeight: 44)
        }
        .frame(maxWidth: 520)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }

    private func step(_ number: Int, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(number)")
                .font(.subheadline.bold().monospacedDigit())
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.1), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func method(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).fontWeight(.semibold)
            Text(text).foregroundStyle(.secondary)
        }
    }

    private func openStikDebug() {
        // script-name=legacy: скрипт StikDebug, который обрабатывает brk #0x69 из QEMU
        // (сборка UTM) и подготавливает память под JIT на iOS 26+
        guard let url = URL(string: "stikjit://enable-jit?bundle-id=\(bundleID)&script-name=legacy") else { return }
        UIApplication.shared.open(url) { ok in
            stikError = !ok
        }
    }
}
