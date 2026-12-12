//
//  SupportivePromptsView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/12/26.
//

import SwiftUI

// The "Recovery, one day at a time" screen (CSBS-58): a small set
// of supportive prompts for difficult days, rotated by date so
// each day gets its own gentle thought. Written to go softly —
// no pressure, no scores, no streaks.
struct SupportivePromptsView: View {

    // MARK: - Prompts

    // Every supportive prompt, in rotation order.
    private static let prompts: [String] = [

        "You don't have to have a good day to have a day worth showing up for.",

        "Rest is not quitting. You are allowed to move slowly.",

        "You have made it through hard moments before. That strength is still in you.",

        "One small step counts — even if it's just getting through this hour.",

        "You don't owe anyone progress today. You only have to be here.",

        "It's okay to ask for help. It always has been.",

        "Feelings are weather. They pass through; they don't get to stay forever.",

        "Being gentle with yourself is how you last.",

        "You can set down what you're carrying, even for a few minutes.",

        "Today doesn't have to look like yesterday. Tomorrow doesn't have to look like today.",

        "You are not behind. There is no schedule you're failing.",

        "Keep taking it one day at a time. That has always been enough."
    ]

    // MARK: - Today's Prompt

    // The prompt shown is chosen by the calendar day, so each day
    // gets its own thought and revisits on the same day are
    // stable — no randomness, no streak pressure.
    private var todaysPrompt: String {

        let dayOfYear =
            Calendar.current.ordinality(
                of: .day,
                in: .year,
                for: Date()
            ) ?? 1

        let promptIndex = (dayOfYear - 1) % Self.prompts.count

        return Self.prompts[promptIndex]
    }

    // The current date, shown small under the card's label.
    private var dateCaption: String {

        Date.now.formatted(
            date: .abbreviated,
            time: .omitted
        )
    }

    // MARK: - Body

    var body: some View {

        ScrollView {

            VStack(spacing: 24) {

                // MARK: Header

                VStack(spacing: 8) {

                    Text("Recovery, One Day at a Time")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(
                        "A gentle thought for difficult days. Faith as an invitation, never a pressure."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                // MARK: Prompt Card

                VStack(spacing: 16) {

                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.orange)

                    Text(
                        "Today's thought — \(dateCaption)"
                    )
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                    Text(todaysPrompt)
                        .font(.title3)
                        .fontWeight(.medium)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

                // MARK: Footer

                Text(
                    "Take what helps, and leave the rest. A new thought arrives with tomorrow."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding()
        }
        .navigationTitle("One Day at a Time")
        .navigationBarTitleDisplayMode(.inline)
    }
}
