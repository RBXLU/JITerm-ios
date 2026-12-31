//
//  SystemMonitor.swift
//  JITerm
//
//  Показатели приложения для экрана «Состояние». Таймер работает,
//  только пока этот экран открыт.
//

import Combine
import Foundation

final class SystemMonitor: ObservableObject {
    /// Загрузка процессора: 1.0 = одно ядро iPhone целиком.
    @Published private(set) var cpu: Double = 0
    @Published private(set) var cpuHistory: [Double] = []
    @Published private(set) var memoryUsed: UInt64 = 0
    /// Сколько ещё можно занять, пока iOS не закроет приложение.
    @Published private(set) var memoryLeft: UInt64 = 0
    @Published private(set) var freeDisk: Int64 = 0
    @Published private(set) var thermal: ProcessInfo.ThermalState = .nominal

    static let historyLength = 60
    private var timer: Timer?

    func start() {
        guard timer == nil else { return }
        sample()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.sample() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    deinit { timer?.invalidate() }

    private func sample() {
        cpu = jt_cpu_usage()
        cpuHistory = Array((cpuHistory + [cpu]).suffix(Self.historyLength))
        memoryUsed = jt_memory_footprint()
        memoryLeft = jt_memory_available()
        thermal = ProcessInfo.processInfo.thermalState
        let values = try? GuestStorage.sharedURL.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        freeDisk = values?.volumeAvailableCapacityForImportantUsage ?? 0
    }

    var thermalText: String {
        switch thermal {
        case .nominal: return "Нормальная"
        case .fair: return "Тёплый"
        case .serious: return "Горячий, iOS снижает скорость"
        case .critical: return "Перегрев"
        @unknown default: return "Неизвестно"
        }
    }

    /// Для снимков экрана в симуляторе.
    func setDemoValues() {
        cpuHistory = (0..<Self.historyLength).map { (index: Int) -> Double in
            let x = Double(index)
            let slow: Double = 0.6 * sin(x / 4)
            let fast: Double = 0.3 * sin(x / 1.7)
            return 1.1 + slow + fast
        }
        cpu = 1.4
        memoryUsed = 1_180_000_000
        memoryLeft = 870_000_000
        freeDisk = 21_400_000_000
    }
}
