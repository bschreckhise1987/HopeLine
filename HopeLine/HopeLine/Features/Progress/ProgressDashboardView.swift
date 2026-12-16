//
//  ProgressDashboardView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/8/26.
//

import Charts
import SwiftUI

// The Progress screen (CSBS-48): the user's badge collection plus a
// summary of their showing-up numbers. Charts of check-in history
// (CSBS-17) will join this screen in a later story.
struct ProgressDashboardView: View {

    // MARK: - State

    // The loaded badge collection. nil means it is still loading.
    @State private var collection: BadgeService.BadgeCollection?

    // True when loading the collection failed, so the screen
    // can offer a retry.
    @State private var loadFailed = false

    // The user's check-in history for the patterns charts.
    // An empty list shows the section's empty state.
    @State private var history: [CheckInHistoryEntry] = []

    // The check-in count and personal goal behind the goal ring.
    @ObservedObject private var goalStore = CheckInGoalStore.shared

    // MARK: - Services

    private let badgeService = BadgeService.shared

    // MoodService is a plain service class, created directly
    // the same way the check-in and My Data screens do.
    private let moodService = MoodService()

    // MARK: - Body

    var body: some View {

        List {

            // MARK: Check-In Goal

            goalSection

            if let collection {

                // MARK: Summary

                summarySection(collection)

                // MARK: Check-In Patterns

                checkInPatternsSection

                // MARK: Badges

                badgesSection(collection)
            } else if loadFailed {

                // MARK: Error

                errorSection
            } else {

                // MARK: Loading

                HStack {

                    Spacer()

                    ProgressView()

                    Spacer()
                }
                .padding(.vertical, 32)
            }
        }
        .navigationTitle("Your Progress")
        .toolbar {

            ToolbarItem(
                placement: .topBarTrailing
            ) {

                GetHelpToolbarItem()
            }
        }
        .task {
            await loadCollection()
            await loadHistory()
            await goalStore.load()
        }
    }

    // MARK: - Goal Section

    // The personal check-in goal: the ring plus a stepper to
    // change the goal. It sits above the summary so showing up
    // is the first thing the screen celebrates.
    private var goalSection: some View {
        Section {

            CheckInGoalRingView(
                count: goalStore.checkInCount,
                goal: goalStore.goal
            )

            Stepper(
                value: Binding(
                    get: {
                        goalStore.goal
                    },
                    set: { newGoal in

                        goalStore.setGoal(
                            newGoal
                        )
                    }
                ),
                in: 1...365
            ) {

                Text(
                    "Goal: \(goalStore.goal) check-ins"
                )
            }
        } header: {
            Text("Your Check-In Goal")
        } footer: {
            Text(
                "Your goal is saved on this device — there's no wrong number."
            )
        }
    }

    // MARK: - Summary Section

    // The showing-up numbers: current streak, total check-ins,
    // and journal entries. Language follows the prototype —
    // counts, never scores.
    private func summarySection(
        _ collection: BadgeService.BadgeCollection
    ) -> some View {
        Section {

            SummaryRow(
                icon: "flame.fill",
                iconColor: .orange,
                title: "Days in a row",
                value: "\(collection.currentStreak)"
            )

            SummaryRow(
                icon: "heart.text.square.fill",
                iconColor: .pink,
                title: "Total check-ins",
                value: "\(collection.checkInCount)"
            )

            SummaryRow(
                icon: "book.closed.fill",
                iconColor: .blue,
                title: "Journal entries",
                value: "\(collection.journalEntryCount)"
            )
        } header: {
            Text("Progress, not perfection")
        }
    }

    // MARK: - Badges Section

    // The badge collection grid. Earned badges are full color with
    // their milestone line; locked badges are dimmed and show what
    // it takes to earn them.
    private func badgesSection(
        _ collection: BadgeService.BadgeCollection
    ) -> some View {
        Section {

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ],
                spacing: 16
            ) {

                ForEach(collection.badges) { userBadge in
                    BadgeCell(userBadge: userBadge)
                }
            }
            .padding(.vertical, 8)
        } header: {
            Text("Small Steps Worth Noticing")
        } footer: {
            Text(
                "\(collection.earnedBadgeCount) of \(collection.badges.count) earned. Badges recognize effort — they never measure your worth."
            )
        }
    }

    // MARK: - Check-In Patterns

    // Charts of the user's check-in history (CSBS-17): check-ins
    // per day, counts by category, and most-named moods, followed
    // by the recent check-in list.
    private var checkInPatternsSection: some View {
        Section {

            if history.isEmpty {

                VStack(spacing: 8) {

                    Image(
                        systemName: "chart.bar.xaxis"
                    )
                    .font(.title)
                    .foregroundStyle(.secondary)

                    Text(
                        "Your patterns will appear after your first check-in."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            } else {

                // MARK: Day Chart

                VStack(
                    alignment: .leading,
                    spacing: 8
                ) {

                    Text("Check-Ins — Last 14 Days")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Chart(dayCounts) { dayCount in

                        BarMark(
                            x: .value(
                                "Day",
                                dayCount.date,
                                unit: .day
                            ),
                            y: .value(
                                "Check-Ins",
                                dayCount.count
                            )
                        )
                    }
                    .frame(height: 140)
                }
                .padding(.vertical, 4)

                // MARK: Category Chart

                VStack(
                    alignment: .leading,
                    spacing: 8
                ) {

                    Text("Check-Ins by Category")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Chart(categoryCounts) { categoryCount in

                        BarMark(
                            x: .value(
                                "Check-Ins",
                                categoryCount.count
                            ),
                            y: .value(
                                "Category",
                                categoryCount.category
                            )
                        )
                    }
                    .frame(
                        height: CGFloat(
                            categoryCounts.count
                        ) * 28 + 24
                    )
                }
                .padding(.vertical, 4)

                // MARK: Mood Chart

                if !topMoodCounts.isEmpty {

                    VStack(
                        alignment: .leading,
                        spacing: 8
                    ) {

                        Text("Most-Named Moods")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Chart(topMoodCounts) { moodCount in

                            BarMark(
                                x: .value(
                                    "Count",
                                    moodCount.count
                                ),
                                y: .value(
                                    "Mood",
                                    moodCount.mood
                                )
                            )
                        }
                        .frame(
                            height: CGFloat(
                                topMoodCounts.count
                            ) * 28 + 24
                        )
                    }
                    .padding(.vertical, 4)
                }

                // MARK: Recent Check-Ins

                ForEach(recentEntries) { entry in
                    RecentCheckInRow(entry: entry)
                }
            }
        } header: {
            Text("Check-In Patterns")
        }
    }

    // MARK: - Chart Data

    // Check-in counts for each of the last 14 days, oldest first.
    private var dayCounts: [DayCheckInCount] {

        let calendar = Calendar.current

        let countsByDay = Dictionary(
            grouping: history.compactMap(\.createdAt)
        ) { calendar.startOfDay(for: $0) }
        .mapValues(\.count)

        let today = calendar.startOfDay(for: Date())

        return (0..<14).compactMap { offset in

            calendar.date(
                byAdding: .day,
                value: offset - 13,
                to: today
            )
        }
        .map { day in

            DayCheckInCount(
                date: day,
                count: countsByDay[day] ?? 0
            )
        }
    }

    // Total check-ins per category, largest first.
    private var categoryCounts: [CategoryCount] {

        Dictionary(
            grouping: history,
            by: \.category
        )
        .map { category, entries in

            CategoryCount(
                category: category,
                count: entries.count
            )
        }
        .sorted { $0.count > $1.count }
    }

    // Total times each mood was named, largest first.
    private var moodCounts: [MoodCount] {

        let allMoodNames = history.flatMap { entry in
            entry.moodSelections.map(\.moodName)
        }

        return Dictionary(
            grouping: allMoodNames,
            by: { $0 }
        )
        .map { moodName, moodNames in

            MoodCount(
                mood: moodName,
                count: moodNames.count
            )
        }
        .sorted { $0.count > $1.count }
    }

    // The five most-named moods for the mood chart.
    private var topMoodCounts: [MoodCount] {

        Array(moodCounts.prefix(5))
    }

    // The ten most recent check-ins, newest first.
    private var recentEntries: [CheckInHistoryEntry] {

        Array(
            history
                .sorted { lhs, rhs in

                    (lhs.createdAt ?? .distantPast)
                        > (rhs.createdAt ?? .distantPast)
                }
                .prefix(10)
        )
    }

    // MARK: - Error Section

    // Shown when the badge collection could not be loaded.
    private var errorSection: some View {
        Section {

            VStack(spacing: 12) {

                Text("We couldn't load your progress.")
                    .font(.headline)

                Text("Check your connection and try again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Try Again") {
                    Task {
                        await loadCollection()
                    }
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
    }

    // MARK: - Load Collection

    // Loads the badge collection. A failure shows the retry state
    // instead of an empty screen.
    private func loadCollection() async {

        loadFailed = false

        do {
            collection = try await badgeService
                .fetchBadgeCollection()
        } catch {
            loadFailed = true
        }
    }

    // MARK: - Load History

    // Loads the check-in history for the patterns charts. A
    // failure leaves the section in its empty state rather
    // than blocking the rest of the screen.
    private func loadHistory() async {

        if let entries = try? await moodService
            .fetchCheckInHistory() {
            history = entries
        }
    }
}

// MARK: - Summary Row

// One count row in the summary section: icon, title, and value.
private struct SummaryRow: View {

    let icon: String
    let iconColor: Color
    let title: String
    let value: String

    var body: some View {

        HStack {

            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .frame(width: 28)

            Text(title)

            Spacer()

            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Badge Cell

// One badge in the collection grid. Earned badges show their icon
// in color with the milestone subtitle; locked badges are dimmed
// with a lock and the requirement that earns them.
private struct BadgeCell: View {

    let userBadge: UserBadge

    var body: some View {

        VStack(
            alignment: .center,
            spacing: 8
        ) {

            ZStack {

                Circle()
                    .fill(
                        userBadge.isEarned
                            ? userBadge.badge.iconColor.opacity(0.12)
                            : Color(.secondarySystemBackground)
                    )

                Image(
                    systemName: userBadge.isEarned
                        ? userBadge.badge.icon
                        : "lock.fill"
                )
                .font(.title2)
                .foregroundStyle(
                    userBadge.isEarned
                        ? userBadge.badge.iconColor
                        : .secondary
                )
            }
            .frame(
                width: 56,
                height: 56
            )

            Text(userBadge.badge.title)
                .font(.caption)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .foregroundStyle(
                    userBadge.isEarned ? .primary : .secondary
                )

            Text(
                userBadge.isEarned
                    ? userBadge.badge.subtitle
                    : userBadge.badge.requirementDescription
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .opacity(userBadge.isEarned ? 1 : 0.7)
    }
}

// MARK: - Day Check-In Count

// One day's check-in total for the day chart.
private struct DayCheckInCount: Identifiable {

    let date: Date
    let count: Int

    var id: Date {
        date
    }
}

// MARK: - Category Count

// One category's check-in total for the category chart.
private struct CategoryCount: Identifiable {

    let category: String
    let count: Int

    var id: String {
        category
    }
}

// MARK: - Mood Count

// One mood's named total for the mood chart.
private struct MoodCount: Identifiable {

    let mood: String
    let count: Int

    var id: String {
        mood
    }
}

// MARK: - Recent Check-In Row

// One recent check-in in the history list: date, category,
// the moods named, and an optional note.
private struct RecentCheckInRow: View {

    let entry: CheckInHistoryEntry

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 6
        ) {

            HStack {

                Text(dateText)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Spacer()

                Text(entry.category)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Color.blue.opacity(0.12)
                    )
                    .foregroundStyle(.blue)
                    .clipShape(
                        Capsule()
                    )
            }

            if !moodNamesText.isEmpty {

                Text(moodNamesText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let notes = entry.notes {

                Text(notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }

    // The check-in's date and time, or an empty string when
    // the timestamp is missing.
    private var dateText: String {

        guard let createdAt = entry.createdAt else {
            return ""
        }

        return createdAt.formatted(
            date: .abbreviated,
            time: .shortened
        )
    }

    // The mood names joined into one readable line.
    private var moodNamesText: String {

        entry.moodSelections
            .map(\.moodName)
            .joined(separator: ", ")
    }
}
