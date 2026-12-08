//
//  ProgressDashboardView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/8/26.
//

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

    // MARK: - Services

    private let badgeService = BadgeService.shared

    // MARK: - Body

    var body: some View {

        List {

            if let collection {

                // MARK: Summary

                summarySection(collection)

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
        .task {
            await loadCollection()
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
