//
//  CheckInHistoryEntry.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/9/26.
//

import Foundation

// One saved check-in with its selected moods, as fetched for the
// Progress screen's charts and history list. The moodSelections
// are the mood_selections rows linked to this check-in.
struct CheckInHistoryEntry: Codable, Identifiable {

    let id: UUID
    let category: String
    let notes: String?
    let createdAt: Date?
    let moodSelections: [HistoryMoodSelection]

    enum CodingKeys: String, CodingKey {
        case id
        case category
        case notes
        case createdAt = "created_at"
        case moodSelections = "mood_selections"
    }
}

// MARK: - History Mood Selection

// The mood name attached to one check-in, decoded from the
// embedded mood_selections rows.
struct HistoryMoodSelection: Codable {

    let moodName: String

    enum CodingKeys: String, CodingKey {
        case moodName = "mood_name"
    }
}
