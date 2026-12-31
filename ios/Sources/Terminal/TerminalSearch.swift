//
//  TerminalSearch.swift
//  JITerm
//
//  Поиск по выводу вкладки (экран + история прокрутки) с подсветкой.
//

import SwiftTerm
import SwiftUI
import UIKit

final class TerminalSearch: ObservableObject {
    struct Match: Equatable {
        let row: Int
        let column: Int
        let length: Int
    }

    @Published private(set) var matches: [Match] = []
    @Published private(set) var current = 0

    private weak var session: TerminalSession?
    private var overlays: [UIView] = []
    private var query = ""
    private var seenVersion = 0
    /// Подсвечиваем только совпадения рядом с текущим: тысячи слоёв тормозили бы прокрутку.
    private static let highlightRadius = 150

    /// Ищет без учёта регистра; текущим становится последнее совпадение (ближе к приглашению).
    func run(_ query: String, in session: TerminalSession) {
        if self.session !== session { clear() }
        self.session = session
        self.query = query
        seenVersion = session.contentVersion
        matches = query.isEmpty ? [] : Self.find(query, in: session.outputLines())
        current = max(0, matches.count - 1)
        show(scroll: true)
    }

    /// Новый вывод или другой размер окна сдвигают строки — подсветка строится заново.
    func refreshIfNeeded() {
        guard let session, !query.isEmpty, session.contentVersion != seenVersion else { return }
        seenVersion = session.contentVersion
        let wasLast = current == max(0, matches.count - 1)
        matches = Self.find(query, in: session.outputLines())
        current = wasLast ? max(0, matches.count - 1) : min(current, max(0, matches.count - 1))
        show(scroll: false)
    }

    func move(by delta: Int) {
        guard !matches.isEmpty else { return }
        current = (current + delta + matches.count) % matches.count
        show(scroll: true)
    }

    func clear() {
        overlays.forEach { $0.removeFromSuperview() }
        overlays = []
        query = ""
        matches = []
        current = 0
    }

    static func find(_ query: String, in lines: [String]) -> [Match] {
        var result: [Match] = []
        for (row, line) in lines.enumerated() {
            var start = line.startIndex
            while start < line.endIndex,
                  let range = line.range(of: query, options: [.caseInsensitive], range: start..<line.endIndex) {
                result.append(Match(row: row,
                                    column: line.distance(from: line.startIndex, to: range.lowerBound),
                                    length: line.distance(from: range.lowerBound, to: range.upperBound)))
                start = range.upperBound
            }
        }
        return result
    }

    private func show(scroll: Bool) {
        overlays.forEach { $0.removeFromSuperview() }
        overlays = []
        guard let view = session?.terminalView, matches.indices.contains(current) else { return }
        let terminal = view.getTerminal()
        guard terminal.cols > 0, terminal.rows > 0 else { return }
        let grid = view.getOptimalFrameSize()
        let cell = CGSize(width: grid.width / CGFloat(terminal.cols), height: grid.height / CGFloat(terminal.rows))
        let selected = matches[current]
        for (index, match) in matches.enumerated() where abs(match.row - selected.row) <= Self.highlightRadius {
            let overlay = UIView(frame: CGRect(x: CGFloat(match.column) * cell.width,
                                               y: CGFloat(match.row) * cell.height,
                                               width: CGFloat(match.length) * cell.width,
                                               height: cell.height))
            overlay.isUserInteractionEnabled = false
            overlay.layer.cornerRadius = 2
            overlay.backgroundColor = UIColor.systemYellow.withAlphaComponent(index == current ? 0.55 : 0.25)
            view.addSubview(overlay)
            overlays.append(overlay)
        }
        if scroll {
            let y = CGFloat(selected.row) * cell.height - view.bounds.height / 2
            let limit = max(0, view.contentSize.height - view.bounds.height)
            view.setContentOffset(CGPoint(x: 0, y: min(max(0, y), limit)), animated: false)
            view.setNeedsDisplay()
        }
    }
}

struct TerminalSearchBar: View {
    @ObservedObject var search: TerminalSearch
    let session: TerminalSession
    let onClose: () -> Void

    @State private var query = ""
    private let refresh = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Найти в терминале", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused($focused)
                    .onSubmit { search.move(by: -1) }
                if !query.isEmpty {
                    Text(search.matches.isEmpty ? "Нет" : "\(search.current + 1) из \(search.matches.count)")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(SwiftUI.Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

            step("chevron.up", "Предыдущее совпадение", -1)
            step("chevron.down", "Следующее совпадение", 1)
            Button("Готово", action: onClose)
                .font(.body.weight(.medium))
                .padding(.leading, 4)
        }
        .padding(.horizontal, 10)
        .frame(height: 48)
        .onAppear {
            focused = true
            if DemoMode.current == .search { query = "python" }
        }
        .onChange(of: query) { search.run($0, in: session) }
        .onChange(of: session.id) { _ in search.run(query, in: session) }
        .onReceive(refresh) { _ in search.refreshIfNeeded() }
        .onDisappear { search.clear() }
    }

    private func step(_ icon: String, _ label: String, _ delta: Int) -> some View {
        Button {
            search.move(by: delta)
        } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .frame(width: 36, height: 44)
        }
        .disabled(search.matches.isEmpty)
        .accessibilityLabel(label)
    }
}
