//
//  MonitorView.swift
//  JITerm
//
//  Экран «Состояние»: нагрузка, память до лимита iOS, нагрев и питание Linux.
//

import SwiftUI

struct MonitorView: View {
    @EnvironmentObject private var vm: VirtualMachine
    @Environment(\.dismiss) private var dismiss
    @StateObject private var monitor = SystemMonitor()
    @State private var confirmPowerOff = false

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Circle().fill(vm.state.color).frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.bootTarget?.title ?? "Linux").font(.headline)
                        Text(stateText).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            Section {
                VStack(alignment: .leading, spacing: 10) {
                    metric("Процессор", String(format: "%.0f %%", monitor.cpu * 100))
                    CPUGraph(values: monitor.cpuHistory)
                        .frame(height: 56)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 8) {
                    metric("Память", "\(formatBytes(Int64(monitor.memoryUsed))) занято")
                    ProgressView(value: memoryFraction)
                        .tint(memoryIsLow ? .red : .accentColor)
                    Text(memoryText)
                        .font(.footnote)
                        .foregroundStyle(memoryIsLow ? Color.red : Color.secondary)
                }
                .padding(.vertical, 4)
                LabeledContent("Температура", value: monitor.thermalText)
                LabeledContent("Свободно на iPhone", value: formatBytes(monitor.freeDisk))
            } footer: {
                Text("100 % — полностью занятое ядро iPhone, при нескольких ядрах бывает больше.")
            }

            if vm.state.isActive {
                Section("Питание") {
                    Button {
                        vm.reboot()
                        dismiss()
                    } label: {
                        Label("Перезагрузить", systemImage: "arrow.clockwise")
                    }
                    Button(role: .destructive) {
                        confirmPowerOff = true
                    } label: {
                        Label("Выключить", systemImage: "power")
                    }
                    .confirmationDialog("Выключить Linux?", isPresented: $confirmPowerOff, titleVisibility: .visible) {
                        Button("Выключить", role: .destructive) {
                            vm.powerOff()
                            dismiss()
                        }
                    } message: {
                        Text("Чтобы запустить его снова, нужно будет перезапустить приложение.")
                    }
                }
            }
        }
        .navigationTitle("Состояние")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } }
        }
        .onAppear {
            if DemoMode.current != nil { monitor.setDemoValues() } else { monitor.start() }
        }
        .onDisappear { monitor.stop() }
    }

    private var stateText: String {
        guard vm.state == .running, let start = vm.bootStartedAt else { return vm.state.title }
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ru_RU")
        formatter.calendar = calendar
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = [.day, .hour, .minute]
        let uptime = formatter.string(from: max(60, Date().timeIntervalSince(start))) ?? ""
        return "Работает \(uptime)"
    }

    private var memoryFraction: Double {
        let total = monitor.memoryUsed + monitor.memoryLeft
        return total > 0 ? Double(monitor.memoryUsed) / Double(total) : 0
    }

    private var memoryIsLow: Bool {
        monitor.memoryLeft > 0 && monitor.memoryLeft < 200_000_000
    }

    private var memoryText: String {
        if monitor.memoryLeft == 0 { return "Лимит iOS неизвестен." }
        let left = formatBytes(Int64(monitor.memoryLeft))
        return memoryIsLow
            ? "До закрытия приложения осталось \(left). Уменьшите память в настройках виртуальной машины."
            : "До лимита iOS ещё \(left)."
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary).monospacedDigit()
        }
    }
}

private struct CPUGraph: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geo in
            let top = max(1, values.max() ?? 1)
            let step = geo.size.width / CGFloat(SystemMonitor.historyLength - 1)
            let points = values.enumerated().map { (index: Int, value: Double) -> CGPoint in
                let fromEnd = CGFloat(values.count - 1 - index)
                let level = CGFloat(value / top)
                return CGPoint(x: geo.size.width - fromEnd * step, y: geo.size.height * (1 - level))
            }
            ZStack {
                if let first = points.first, let last = points.last {
                    Path { path in
                        path.move(to: CGPoint(x: first.x, y: geo.size.height))
                        points.forEach { path.addLine(to: $0) }
                        path.addLine(to: CGPoint(x: last.x, y: geo.size.height))
                        path.closeSubpath()
                    }
                    .fill(Color.accentColor.opacity(0.18))
                }
                Path { $0.addLines(points) }
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
        }
    }
}
