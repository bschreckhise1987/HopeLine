//
//  Badge.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/8/26.
//

import SwiftUI

// MARK: - Badge Requirement

// The measure a badge watches and the amount it takes to earn it.
enum BadgeRequirement {

    case consecutiveCheckInDays(Int)
    case totalCheckIns(Int)
    case journalEntries(Int)
}

// MARK: - Badge

// One badge definition in the collection: identity, tone, and the
// requirement that earns it. Badge language follows the prototype —
// recognizing effort without ever scoring the person.
struct Badge: Identifiable {

    let id: String
    let title: String
    let subtitle: String
    let requirement: BadgeRequirement
    let icon: String
    let iconColor: Color

    // A short human phrase for what the badge takes, shown on
    // locked badges so every requirement is visible up front.
    var requirementDescription: String {

        switch requirement {

        case .consecutiveCheckInDays(let days):
            return "\(days) days in a row"

        case .totalCheckIns(let count):
            return "\(count) check-ins"

        case .journalEntries(let count):
            return "\(count) journal entries"
        }
    }
}

// MARK: - Badge Collection

// Every badge HopeLine awards, in display order: showing-up
// streaks first, then check-in totals, then journaling milestones.
extension Badge {

    static let allBadges: [Badge] = [

        // MARK: Showing-Up Streaks

        Badge(
            id: "streak-3",
            title: "Three Days Running",
            subtitle: "You kept showing up.",
            requirement: .consecutiveCheckInDays(3),
            icon: "flame.fill",
            iconColor: .orange
        ),

        Badge(
            id: "streak-7",
            title: "You Kept Coming Back",
            subtitle: "A full week of check-ins.",
            requirement: .consecutiveCheckInDays(7),
            icon: "flame.fill",
            iconColor: .orange
        ),

        Badge(
            id: "streak-14",
            title: "Two Weeks of Showing Up",
            subtitle: "Fourteen days in a row.",
            requirement: .consecutiveCheckInDays(14),
            icon: "flame.fill",
            iconColor: .orange
        ),

        Badge(
            id: "streak-30",
            title: "A Whole Month",
            subtitle: "Thirty days of returning.",
            requirement: .consecutiveCheckInDays(30),
            icon: "flame.fill",
            iconColor: .orange
        ),

        // MARK: Check-In Milestones

        Badge(
            id: "checkin-1",
            title: "First Check-In",
            subtitle: "You started.",
            requirement: .totalCheckIns(1),
            icon: "heart.circle.fill",
            iconColor: .pink
        ),

        Badge(
            id: "checkin-10",
            title: "Ten Check-Ins",
            subtitle: "Ten times you paused to notice.",
            requirement: .totalCheckIns(10),
            icon: "heart.circle.fill",
            iconColor: .pink
        ),

        Badge(
            id: "checkin-25",
            title: "Twenty-Five Check-Ins",
            subtitle: "You kept making space.",
            requirement: .totalCheckIns(25),
            icon: "heart.circle.fill",
            iconColor: .pink
        ),

        Badge(
            id: "checkin-50",
            title: "Fifty Check-Ins",
            subtitle: "Fifty moments of honesty.",
            requirement: .totalCheckIns(50),
            icon: "heart.circle.fill",
            iconColor: .pink
        ),

        Badge(
            id: "checkin-100",
            title: "One Hundred Check-Ins",
            subtitle: "A hundred times you showed up.",
            requirement: .totalCheckIns(100),
            icon: "heart.circle.fill",
            iconColor: .pink
        ),

        // MARK: Journaling Milestones

        Badge(
            id: "journal-1",
            title: "You Made Space",
            subtitle: "Your first journal entry.",
            requirement: .journalEntries(1),
            icon: "book.closed.fill",
            iconColor: .blue
        ),

        Badge(
            id: "journal-10",
            title: "Ten Reflections",
            subtitle: "Ten entries of honest writing.",
            requirement: .journalEntries(10),
            icon: "book.closed.fill",
            iconColor: .blue
        ),

        Badge(
            id: "journal-25",
            title: "Twenty-Five Reflections",
            subtitle: "You kept coming back to the page.",
            requirement: .journalEntries(25),
            icon: "book.closed.fill",
            iconColor: .blue
        ),

        Badge(
            id: "journal-50",
            title: "Fifty Reflections",
            subtitle: "A whole notebook of steps.",
            requirement: .journalEntries(50),
            icon: "book.closed.fill",
            iconColor: .blue
        )
    ]
}

// MARK: - User Badge

// One badge paired with the signed-in user's earned state.
struct UserBadge: Identifiable {

    let badge: Badge
    let isEarned: Bool

    var id: String {
        badge.id
    }
}
