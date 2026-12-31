//
//  SnippetsView.swift
//  JITerm
//
//  Быстрые команды: список, запуск и редактор своих команд.
//

import SwiftUI

struct SnippetsView: View {
    /// Отправить команду в терминал; nil — открыто из настроек, только редактирование.
    var onRun: ((Snippet) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var vm: VirtualMachine
    @ObservedObject private var store = SnippetStore.shared
    @State private var editing: Snippet?

    var body: some View {
        List {
            Section {
                ForEach(store.items) { snippet in
                    row(snippet) { onRun == nil ? edit(snippet) : run(snippet) }
                        .swipeActions(edge: .trailing) {
                            Button("Удалить", role: .destructive) {
                                store.items.removeAll { $0.id == snippet.id }
                            }
                            Button("Изменить") { edit(snippet) }
                                .tint(AppColor.action)
                        }
                }
                .onMove { store.items.move(fromOffsets: $0, toOffset: $1) }
                Button {
                    editing = Snippet(title: "", command: "")
                } label: {
                    Label("Добавить команду", systemImage: "plus")
                }
            } header: {
                Text("Мои команды")
            } footer: {
                if !store.items.isEmpty {
                    Text("Смахните влево, чтобы изменить или удалить.")
                }
            }
            Section("Готовые") {
                ForEach(SnippetStore.builtIn(for: vm.bootTarget?.id ?? BootTarget.builtInID), id: \.command) { snippet in
                    row(snippet) {
                        if onRun == nil {
                            // Готовую команду нельзя изменить — предлагаем свою копию
                            edit(Snippet(title: snippet.title, command: snippet.command, runs: snippet.runs))
                        } else {
                            run(snippet)
                        }
                    }
                }
            }
        }
        .navigationTitle("Быстрые команды")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { snippet in
            NavigationStack { SnippetEditor(snippet: snippet) }
        }
    }

    private func row(_ snippet: Snippet, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(snippet.title)
                        .foregroundStyle(Color.primary)
                    Text(snippet.command)
                        .font(.footnote.monospaced())
                        .foregroundStyle(Color.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                if onRun != nil {
                    Image(systemName: snippet.runs ? "play.fill" : "text.insert")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityLabel(snippet.runs ? "Выполнить" : "Вставить")
                }
            }
            .contentShape(Rectangle())
        }
    }

    private func run(_ snippet: Snippet) {
        dismiss()
        onRun?(snippet)
    }

    private func edit(_ snippet: Snippet) { editing = snippet }
}

struct SnippetEditor: View {
    @State var snippet: Snippet
    @Environment(\.dismiss) private var dismiss

    private var isValid: Bool {
        !snippet.command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section("Название") {
                TextField("Например: запустить бота", text: $snippet.title)
            }
            Section("Команда") {
                TextField("python3 ~/bot.py", text: $snippet.command, axis: .vertical)
                    .font(.body.monospaced())
                    .lineLimit(3...8)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Section {
                Toggle("Выполнять сразу", isOn: $snippet.runs)
            } footer: {
                Text(snippet.runs ? "Команда запустится по нажатию." : "Команда вставится в строку, Enter нажмёте сами.")
            }
        }
        .navigationTitle("Команда")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Отмена") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Сохранить") { save() }
                    .disabled(!isValid)
            }
        }
    }

    private func save() {
        if snippet.title.trimmingCharacters(in: .whitespaces).isEmpty {
            snippet.title = String(snippet.command.split(separator: "\n").first ?? "Команда")
        }
        SnippetStore.shared.upsert(snippet)
        dismiss()
    }
}
