//
//  InlineNLPField.swift
//  Aether
//
//  Zero-border inline text input that powers task creation (Section 2A / 4A).
//  As the user types, recognized NLP tokens (dates, times, locations, recurring
//  intervals) are highlighted in-place with a soft glowing capsule tag overlaid
//  inside the field. On commit, tokens are stripped and mapped into metadata.
//

import SwiftUI

public struct InlineNLPField: View {
    @Binding var text: String
    public var placeholder: String
    public var onCommit: (NLPParser.ParseResult) -> Void

    @FocusState private var focused: Bool
    @State private var parse: NLPParser.ParseResult?

    public init(text: Binding<String>,
                placeholder: String = "Add a task…",
                onCommit: @escaping (NLPParser.ParseResult) -> Void) {
        self._text = text
        self.placeholder = placeholder
        self.onCommit = onCommit
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            // Highlight overlay drawn beneath the (clear) TextField text.
            highlightedAttributed
                .font(Aether.Typography.task())
                .allowsHitTesting(false)

            TextField(placeholder, text: $text, axis: .horizontal)
                .font(Aether.Typography.task())
                .tracking(Aether.Typography.taskTracking)
                .foregroundStyle(.white.opacity(0.92))
                .tint(Aether.Palette.cerulean)
                .focused($focused)
                .submitLabel(.done)
                .onChange(of: text) { _, newValue in
                    parse = NLPParser.parse(newValue)   // real-time scan
                }
                .onSubmit {
                    let result = parse ?? NLPParser.parse(text)
                    onCommit(result)
                    text = ""
                    parse = nil
                }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .onAppear { focused = true }   // immediately deploy keyboard
    }

    /// Builds an AttributedString that renders glowing capsules under tokens.
    private var highlightedAttributed: Text {
        guard let parse, !parse.tokens.isEmpty else {
            return Text(verbatim: text).foregroundColor(.clear)
        }
        var attributed = AttributedString(text)
        for token in parse.tokens {
            if let r = Range(token.range, in: text),
               let lower = AttributedString.Index(r.lowerBound, within: attributed),
               let upper = AttributedString.Index(r.upperBound, within: attributed) {
                let tint = color(for: token.kind)
                attributed[lower..<upper].backgroundColor = tint.opacity(0.22)
                attributed[lower..<upper].foregroundColor = tint
            }
        }
        return Text(attributed)
    }

    private func color(for kind: NLPParser.TokenKind) -> Color {
        switch kind {
        case .date, .time: return Aether.Palette.cerulean
        case .location:    return Aether.Palette.emerald
        case .interval:    return Aether.Palette.amber
        }
    }
}
