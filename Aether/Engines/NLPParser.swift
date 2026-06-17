//
//  NLPParser.swift
//  Aether
//
//  Real-Time Inline NLP Parser (Section 4A).
//
//  As the user types, every entry passes through a regex scanning array that
//  detects dates, times, geographic locations, and recurring intervals. The
//  parser returns:
//      • a list of `Token` ranges to be highlighted inline (glowing capsule tag)
//      • a `ParseResult` mapping recognized values into task metadata
//      • a `cleanedTitle` with tokens stripped out (committed task title)
//
//  Implementation note: this uses NSDataDetector for robust date/time/place
//  extraction, augmented by bespoke regex for recurrence and "at <Place>" cues.
//

import Foundation

public struct NLPParser {

    // MARK: - Token model

    public enum TokenKind: String, Sendable {
        case date         // due_date contribution
        case time         // due_date contribution
        case location     // trigger_location
        case interval     // interval_loop
    }

    public struct Token: Hashable, Sendable {
        public let kind: TokenKind
        public let range: Range<String.Index>
        public let matchedText: String
    }

    public struct ParseResult: Sendable {
        public var cleanedTitle: String
        public var dueDate: Date?
        public var locationLabel: String?
        public var intervalLoop: IntervalLoop?
        public var tokens: [Token]   // ranges in the ORIGINAL string
    }

    // MARK: - Recurrence regex (Section 4A interval_loop)

    /// Matches: "every day", "daily", "weekly", "every 2 weeks",
    /// "every monday", "each month", etc.
    private static let recurrenceRegex = try! NSRegularExpression(
        pattern: #"(?i)\b(?:every|each)\s+(?:(\d+)\s+)?(minute|hour|day|week|month|year)s?\b|\b(daily|hourly|weekly|monthly|yearly)\b|\bevery\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b"#
    )

    /// Matches an explicit place cue: "at Home", "at the Office", "near Gym".
    /// Captures the place token (Title-cased word(s)).
    private static let locationRegex = try! NSRegularExpression(
        pattern: #"(?i)\b(?:at|near|@)\s+(?:the\s+)?([A-Z][\w''-]*(?:\s+[A-Z][\w''-]*){0,2})\b"#
    )

    private static let weekdayMap: [String: Int] = [
        "sunday": 1, "monday": 2, "tuesday": 3, "wednesday": 4,
        "thursday": 5, "friday": 6, "saturday": 7
    ]

    // MARK: - Public API

    /// Parse the raw input string in full.
    public static func parse(_ input: String, referenceDate: Date = .now) -> ParseResult {
        var tokens: [Token] = []
        var dueDate: Date?
        var locationLabel: String?
        var interval: IntervalLoop?

        let nsRange = NSRange(input.startIndex..<input.endIndex, in: input)

        // 1) Dates & times via NSDataDetector.
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            detector.enumerateMatches(in: input, range: nsRange) { match, _, _ in
                guard let match, let r = Range(match.range, in: input) else { return }
                if let d = match.date {
                    dueDate = d
                    let hasTimeComponent = Calendar.current.component(.hour, from: d) != 0
                    tokens.append(Token(kind: hasTimeComponent ? .time : .date,
                                        range: r,
                                        matchedText: String(input[r])))
                }
            }
        }

        // 2) Recurrence.
        if let m = recurrenceRegex.firstMatch(in: input, range: nsRange),
           let r = Range(m.range, in: input) {
            interval = buildInterval(from: m, in: input)
            tokens.append(Token(kind: .interval, range: r, matchedText: String(input[r])))
        }

        // 3) Location cue.
        if let m = locationRegex.firstMatch(in: input, range: nsRange),
           let full = Range(m.range, in: input),
           m.numberOfRanges > 1,
           let placeRange = Range(m.range(at: 1), in: input) {
            locationLabel = String(input[placeRange])
            tokens.append(Token(kind: .location, range: full, matchedText: String(input[full])))
        }

        // 4) Build the cleaned title by removing all token ranges.
        let cleaned = strip(tokens: tokens, from: input)

        return ParseResult(
            cleanedTitle: cleaned,
            dueDate: dueDate,
            locationLabel: locationLabel,
            intervalLoop: interval,
            tokens: tokens.sorted { $0.range.lowerBound < $1.range.lowerBound }
        )
    }

    // MARK: - Helpers

    private static func buildInterval(from match: NSTextCheckingResult, in input: String) -> IntervalLoop {
        func group(_ i: Int) -> String? {
            guard i < match.numberOfRanges,
                  let r = Range(match.range(at: i), in: input) else { return nil }
            return String(input[r]).lowercased()
        }

        // Pattern group 1 = step number, group 2 = unit word.
        if let unitWord = group(2) {
            let step = group(1).flatMap { Int($0) } ?? 1
            let unit = IntervalLoop.Unit(rawValue: unitWord) ?? .day
            return IntervalLoop(unit: unit, step: step)
        }
        // Group 3 = daily/weekly/etc.
        if let shorthand = group(3) {
            switch shorthand {
            case "daily":   return IntervalLoop(unit: .day)
            case "hourly":  return IntervalLoop(unit: .hour)
            case "weekly":  return IntervalLoop(unit: .week)
            case "monthly": return IntervalLoop(unit: .month)
            case "yearly":  return IntervalLoop(unit: .year)
            default: break
            }
        }
        // Group 4 = explicit weekday.
        if let weekday = group(4), let dow = weekdayMap[weekday] {
            return IntervalLoop(unit: .week, step: 1, weekdays: [dow])
        }
        return IntervalLoop(unit: .day)
    }

    /// Remove token substrings, collapse whitespace, and trim.
    private static func strip(tokens: [Token], from input: String) -> String {
        guard !tokens.isEmpty else {
            return input.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Remove from the back so indices stay valid.
        var result = input
        for token in tokens.sorted(by: { $0.range.lowerBound > $1.range.lowerBound }) {
            result.replaceSubrange(token.range, with: "")
        }
        // Collapse multiple spaces.
        let collapsed = result.replacingOccurrences(
            of: #"\s{2,}"#, with: " ", options: .regularExpression
        )
        return collapsed.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
