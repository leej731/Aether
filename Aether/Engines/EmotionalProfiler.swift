//
//  EmotionalProfiler.swift
//  Aether
//
//  Maps a chosen "life focus" word to an emotional color profile that retints
//  the ambient background mesh (Section 3, Step 4: System Calibration).
//
//  This is a lightweight, fully on-device lexical classifier. It scores the
//  word against affective categories and returns the dominant tint. No network
//  dependency — keeps onboarding instant and private.
//

import SwiftUI

public struct EmotionalProfiler {

    public enum Profile: String, CaseIterable {
        case productive   // Work, Career, Hustle
        case vital        // Health, Fitness, Body
        case creative     // Design, Art, Music
        case social       // Family, Friends, Love
        case mindful      // Calm, Rest, Mind
        case neutral

        /// Tint hex used to seed the ListCategory.emotionalTintHex.
        public var tintHex: String {
            switch self {
            case .productive: return "#007AFF"   // cerulean — clarity / drive
            case .vital:      return "#34C759"   // emerald — vitality
            case .creative:   return "#AF52DE"   // violet — imagination
            case .social:     return "#FF2D55"   // rose — connection
            case .mindful:    return "#5AC8FA"   // sky — serenity
            case .neutral:    return "#8E8E93"   // graphite
            }
        }
    }

    /// Keyword lexicon per profile (lowercased stems).
    private static let lexicon: [Profile: [String]] = [
        .productive: ["work", "career", "job", "office", "hustle", "business", "project", "study", "school", "finance", "money"],
        .vital:      ["health", "fitness", "gym", "workout", "run", "body", "diet", "sleep", "wellness", "medical", "doctor"],
        .creative:   ["design", "art", "music", "write", "writing", "craft", "create", "draw", "photo", "build", "code"],
        .social:     ["family", "friends", "love", "kids", "partner", "social", "people", "relationship", "community"],
        .mindful:    ["calm", "rest", "mind", "meditate", "peace", "spirit", "focus", "zen", "breathe", "journal"]
    ]

    /// Classify a focus word into an emotional profile.
    public static func classify(_ raw: String) -> Profile {
        let word = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else { return .neutral }

        var best: (Profile, Int) = (.neutral, 0)
        for (profile, stems) in lexicon {
            let score = stems.reduce(0) { acc, stem in
                acc + (word.contains(stem) ? 1 : 0)
            }
            if score > best.1 { best = (profile, score) }
        }
        return best.1 > 0 ? best.0 : .neutral
    }

    public static func tint(for word: String) -> Color {
        Color(hex: classify(word).tintHex)
    }

    public static func tintHex(for word: String) -> String {
        classify(word).tintHex
    }
}
