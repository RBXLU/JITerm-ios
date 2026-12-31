//
//  Components.swift
//  JITerm
//
//  Общие цвета, кнопки и элементы, из которых собраны экраны.
//

import SwiftUI
import UIKit

enum AppColor {
    /// Заливка кнопок и активных клавиш: белый текст на ней читается (контраст 5,1:1).
    static let action = Color(red: 0x3b / 255, green: 0x66 / 255, blue: 0xd9 / 255)
}

/// Главная кнопка экрана — одна на экран.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(AppColor.action.opacity(configuration.isPressed ? 0.75 : 1),
                        in: RoundedRectangle(cornerRadius: 14))
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Второстепенная кнопка той же формы.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.primary.opacity(configuration.isPressed ? 0.16 : 0.08),
                        in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Строка списка настроек с цветной иконкой, как в «Настройках» iOS.
struct SettingsRow: View {
    let title: String
    let icon: String
    let color: Color
    var value: String = ""

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: RoundedRectangle(cornerRadius: 7))
                .accessibilityHidden(true)
            Text(title)
            Spacer(minLength: 8)
            if !value.isEmpty {
                Text(value)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

/// Системное окно «Поделиться».
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct SharedFile: Identifiable {
    let url: URL
    var id: String { url.path }
}

extension VirtualMachine.State {
    var title: String {
        switch self {
        case .idle: return "Не запущен"
        case .waitingForJIT: return "Ждёт включения JIT"
        case .booting: return "Загружается"
        case .running: return "Работает"
        case .stopped: return "Выключен"
        case .failed: return "Ошибка запуска"
        }
    }

    var color: Color {
        switch self {
        case .running: return .green
        case .booting, .waitingForJIT: return .orange
        case .failed: return .red
        case .idle, .stopped: return .gray
        }
    }
}

func formatBytes(_ bytes: Int64) -> String {
    bytes.formatted(.byteCount(style: .file).locale(Locale(identifier: "ru_RU")))
}
