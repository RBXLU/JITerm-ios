//
//  Snippets.swift
//  JITerm
//
//  Быстрые команды: готовые (зависят от запущенной системы) и свои.
//

import Combine
import Foundation

struct Snippet: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var command: String
    /// true — сразу выполнить (Enter), false — только вставить в строку.
    var runs = true

    /// Текст для терминала. Переносы внутри команды превращаются в Enter.
    var terminalText: String {
        let body = command.trimmingCharacters(in: .newlines).replacingOccurrences(of: "\n", with: "\r")
        return runs ? body + "\r" : body
    }
}

final class SnippetStore: ObservableObject {
    static let shared = SnippetStore()

    @Published var items: [Snippet] {
        didSet { save() }
    }

    private init() {
        let data = UserDefaults.standard.data(forKey: SettingsKey.snippets)
        items = data.flatMap { try? JSONDecoder().decode([Snippet].self, from: $0) } ?? []
    }

    /// Добавляет команду или сохраняет изменения существующей.
    func upsert(_ snippet: Snippet) {
        if let index = items.firstIndex(where: { $0.id == snippet.id }) {
            items[index] = snippet
        } else {
            items.append(snippet)
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: SettingsKey.snippets)
        }
    }

    /// Готовые команды для запущенной системы.
    static func builtIn(for distro: String) -> [Snippet] {
        let update: String, install: String
        switch distro {
        case "debian":
            update = "apt update && apt upgrade"
            install = "apt install "
        case "arch":
            update = "pacman -Syu"
            install = "pacman -S "
        default:
            update = "apk update && apk upgrade"
            install = "apk add "
        }
        return [
            Snippet(title: "Обновить пакеты", command: update),
            Snippet(title: "Установить пакет…", command: install, runs: false),
            Snippet(title: "Процессы и память", command: "htop"),
            Snippet(title: "Свободное место на диске", command: "df -h /"),
            Snippet(title: "Файлы с iPhone", command: "cd ~/shared && ls -lah"),
            Snippet(title: "Веб-сервер из общей папки (порт 8000)", command: "cd ~/shared && python3 -m http.server 8000"),
            Snippet(title: "Остановить рабочий стол", command: "jiterm-desktop stop"),
        ]
    }
}
