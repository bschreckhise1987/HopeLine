//
//  CheckInGoalRingView.swift
//  HopeLine
//

//  Created by StalkyTwig1987 on 12/15/26.
//

import SwiftUI

// The personal check-in goal ring, shown on Home and Progress: a
// ring that fills toward the user's goal, their count of showing
// up, and an encouraging line. The language is deliberately about
// showing up — the ring celebrates effort and never frames the
// count as a measure of worth.
struct CheckInGoalRingView: View {

    // The user's saved check-in count.
    let count: Int

    // The user's check-in goal.
    let goal: Int

    // MARK: - Progress

    // How full the ring is, capped at one full circle so a
    // passed goal doesn't overdraw the ring.
    private var progress: Double {

        guard goal > 0 else {
            return 0
        }

        return
            min(
                Double(count) / Double(goal),
                1
            )
    }

    // MARK: - Encouraging Language

    // The headline under the ring. The count is the story:
    // days of showing up, never a score.
    private var headline: String {

        if count == 0 {
            return "It starts with one check-in"
        }

        return "\(count) days of showing up"
    }

    // The supporting line under the headline.
    private var subline: String {

        if count >= goal {
            return "Goal reached — and you kept showing up."
        }

        if count == 0 {
            return "Your goal: \(goal) check-ins."
        }

        return "\(goal - count) to go — one check-in at a time."
    }

    // MARK: - Body

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 10
        ) {

            HStack(spacing: 16) {

                // MARK: Ring

                ZStack {

                    // The track the progress draws over.
                    Circle()
                        .stroke(
                            Color(.systemFill),
                            lineWidth: 8
                        )

                    // The progress itself, starting from the top.
                    Circle()
                        .trim(
                            from: 0,
                            to: progress
                        )
                        .stroke(
                            Color.blue,
                            style: StrokeStyle(
                                lineWidth: 8,
                                lineCap: .round
                            )
                        )
                        .rotationEffect(
                            .degrees(-90)
                        )
                        .animation(
                            .easeInOut(duration: 0.6),
                            value: progress
                        )

                    // The count in the ring's center.
                    VStack(spacing: 0) {

                        Text("\(count)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .monospacedDigit()

                        Text("of \(goal)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(
                    width: 84,
                    height: 84
                )
                .accessibilityLabel(
                    "Check-in goal: \(count) of \(goal)"
                )

                // MARK: Encouragement

                VStack(
                    alignment: .leading,
                    spacing: 4
                ) {

                    Text(headline)
                        .font(.headline)

                    Text(subline)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            // MARK: Worth Caption

            Text(
                "This ring celebrates showing up. It never measures your worth."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}
