//
//  RootView.swift
//  JITerm
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var vm: VirtualMachine
    @EnvironmentObject private var appearance: AppearanceController
    @AppStorage(SettingsKey.autostart) private var autostart = true

    var body: some View {
        ZStack {
            Color(appearance.theme.background).ignoresSafeArea()
            switch vm.state {
            case .waitingForJIT:
                JITWaitView()
            case .idle:
                StartView()
            default:
                TerminalScreen()
            }
        }
        .onAppear {
            if let demo = DemoMode.current {
                vm.enterDemo(demo)
            } else if autostart {
                vm.start()
            } else if !vm.jitEnabled {
                vm.start() // покажет экран ожидания JIT
            }
        }
    }
}

/// Показывается, если автозапуск выключен.
struct StartView: View {
    @EnvironmentObject private var vm: VirtualMachine
    @AppStorage(SettingsKey.bootDistro) private var bootDistro = BootTarget.builtInID
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "terminal.fill")
                .font(.system(size: 56, weight: .medium))
                .foregroundStyle(Color.accentColor)
            Text("JITerm")
                .font(.largeTitle.bold())
            Text(DistroCatalog.title(for: bootDistro))
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                vm.start()
            } label: {
                Label("Запустить Linux", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Настройки") { showSettings = true }
                .buttonStyle(SecondaryButtonStyle())
        }
        .frame(maxWidth: 420)
        .padding(20)
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
}
