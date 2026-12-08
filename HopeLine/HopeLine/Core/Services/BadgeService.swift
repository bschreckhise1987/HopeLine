//
//  BadgeService.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/8/26.
//

import Foundation
import Supabase

// Computes the signed-in user's badge collection from the data they
// have already saved: check-in history for streaks and totals, journal
// entries for journaling milestones. Badges are derived on demand
// rather than stored, so there is no badge table to keep in sync.
final class BadgeService {

    // MARK: - Singleton

    static let shared = BadgeService()

    private init() {}

    // MARK: - Properties

    // The shared Supabase client used for all badge queries.
    private let supabase = SupabaseManager.shared.client

    // MARK: - Badge Collection

    // Everything the Progress screen shows: the user's current
    // streak, their totals, and every badge with its earned state.
    struct BadgeCollection {

        let currentStreak: Int
        let checkInCount: Int
        let journalEntryCount: Int
        let badges: [UserBadge]

        // How many badges the user has earned so far.
        var earnedBadgeCount: Int {
            badges.filter(\.isEarned).count
        }
    }

    // MARK: - Fetch Collection

    // Loads the user's check-in history and journal count, computes
    // the current streak, and evaluates every badge definition.
    func fetchBadgeCollection() async throws -> BadgeCollection {

        let userId = try await supabase.auth.user().id

        let checkIns: [CheckInDate] = try await supabase
            .from("mood_checkins")
            .select("created_at")
            .eq("user_id", value: userId)
            .order("created_at", ascending: false)
            .execute()
            .value

        let journalCountResponse = try await supabase
            .from("journal_entries")
            .select("id", head: true, count: .exact)
            .eq("user_id", value: userId)
            .execute()

        let journalEntryCount = journalCountResponse.count ?? 0
        let checkInCount = checkIns.count
        let currentStreak = computeCurrentStreak(
            checkInDates: checkIns.compactMap(\.createdAt)
        )

        let badges = Badge.allBadges.map { badge in

            UserBadge(
                badge: badge,
                isEarned: isEarned(
                    badge,
                    streak: currentStreak,
                    checkInCount: checkInCount,
                    journalEntryCount: journalEntryCount
                )
            )
        }

        return BadgeCollection(
            currentStreak: currentStreak,
            checkInCount: checkInCount,
            journalEntryCount: journalEntryCount,
            badges: badges
        )
    }

    // MARK: - Streak

    // Counts consecutive calendar days with at least one check-in,
    // ending today (or yesterday when today has no check-in yet —
    // a streak is not broken until a full day is missed).
    private func computeCurrentStreak(checkInDates: [Date]) -> Int {

        let calendar = Calendar.current

        let checkInDays = Set(
            checkInDates.map { calendar.startOfDay(for: $0) }
        )

        guard !checkInDays.isEmpty else {
            return 0
        }

        var streak = 0
        var day = calendar.startOfDay(for: Date())

        if !checkInDays.contains(day) {

            guard let yesterday = calendar.date(
                byAdding: .day,
                value: -1,
                to: day
            ) else {
                return 0
            }

            day = yesterday
        }

        while checkInDays.contains(day) {

            streak += 1

            guard let previousDay = calendar.date(
                byAdding: .day,
                value: -1,
                to: day
            ) else {
                break
            }

            day = previousDay
        }

        return streak
    }

    // MARK: - Earned Check

    // A badge is earned when the matching measure meets or passes
    // the badge's requirement.
    private func isEarned(
        _ badge: Badge,
        streak: Int,
        checkInCount: Int,
        journalEntryCount: Int
    ) -> Bool {

        switch badge.requirement {

        case .consecutiveCheckInDays(let requiredDays):
            return streak >= requiredDays

        case .totalCheckIns(let requiredCount):
            return checkInCount >= requiredCount

        case .journalEntries(let requiredCount):
            return journalEntryCount >= requiredCount
        }
    }
}

// MARK: - Check-In Date

// The lightweight decode shape for the check-in history query, which
// only asks the database for each check-in's timestamp.
private struct CheckInDate: Decodable {

    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case createdAt = "created_at"
    }
}
