//
//  BreathingView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/12/26.
//

import SwiftUI

// The gentle breathing exercise (CSBS-57): a timed inhale/hold/
// exhale animation paced to slow breathing, with a 2-minute
// default duration, pause and resume, and a calm completion
// state. No sign-in or data required.
struct BreathingView: View {

    // MARK: - Environment

    // Dismisses back to the Coping Tools hub.
    @Environment(\.dismiss) private var dismiss

    // MARK: - Phases

    // One breath, in three phases. Each phase's duration paces
    // both the animation and the label shown to the user.
    private enum Phase {

        case inhale
        case hold
        case exhale

        // The length of the phase in seconds.
        var duration: TimeInterval {

            switch self {

            case .inhale:
                return 4

            case .hold:
                return 4

            case .exhale:
                return 6
            }
        }

        // The instruction shown while the phase runs.
        var instruction: String {

            switch self {

            case .inhale:
                return "Breathe in…"

            case .hold:
                return "Hold…"

            case .exhale:
                return "Breathe out…"
            }
        }
    }

    // MARK: - Constants

    // The exercise's total length: two minutes by default.
    private let totalDuration: TimeInterval = 120

    // The timer that paces the exercise, ticking ten times
    // a second.
    private let tickInterval: TimeInterval = 0.1

    // MARK: - State

    // The phase currently running.
    @State private var phase: Phase = .inhale

    // How long the current phase has been running.
    @State private var phaseElapsed: TimeInterval = 0

    // How long the whole exercise has run.
    @State private var totalElapsed: TimeInterval = 0

    // The breathing circle's current size, from 0.45 (resting)
    // to 1.0 (full breath).
    @State private var circleScale: Double = 0.45

    // True when the user has paused the exercise.
    @State private var isPaused = false

    // True when the exercise has finished its full duration.
    @State private var isComplete = false

    // The timer driving the exercise.
    @State private var timer: Timer?

    // MARK: - Body

    var body: some View {

        VStack(spacing: 24) {

            // MARK: Header

            VStack(spacing: 8) {

                Text("Gentle Breathing")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(
                    "Slow down, at your own pace. Follow the circle as it grows and settles."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            Spacer()

            // MARK: Exercise or Completion

            if isComplete {

                completionView
                    .transition(
                        .opacity
                    )
            } else {

                breathingView
                    .transition(
                        .opacity
                    )
            }

            Spacer()

            // MARK: Controls

            if isComplete {

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
            } else {
                controlsView
            }
        }
        .padding()
        .navigationTitle("Gentle Breathing")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {

            startTimer()

            // The first inhale begins as the screen appears.
            applyAnimation(
                for: .inhale
            )
        }
        .onDisappear {
            stopTimer()
        }
    }

    // MARK: - Breathing View

    // The breathing circle and the current instruction. The text
    // sits outside the scaled circle so it stays steady.
    private var breathingView: some View {

        ZStack {

            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(0.22),
                            Color.teal.opacity(0.35)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(
                    width: 220,
                    height: 220
                )
                .scaleEffect(circleScale)

            VStack(spacing: 6) {

                Text(
                    isPaused
                        ? "Paused"
                        : phase.instruction
                )
                .font(.title3)
                .fontWeight(.semibold)

                Text(
                    isPaused
                        ? "Take your time."
                        : "Follow the circle."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Completion View

    // The calm close after the full duration: no scores,
    // no fanfare.
    private var completionView: some View {

        VStack(spacing: 20) {

            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundStyle(.teal)

            Text("Well done.")
                .font(.title)
                .fontWeight(.bold)

            Text(
                "Carry this steadiness with you into the rest of your day."
            )
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }

    // MARK: - Controls

    // Pause and resume, plus a quiet count of the time
    // remaining in the exercise.
    private var controlsView: some View {

        VStack(spacing: 12) {

            Button {
                togglePause()
            } label: {

                Label(
                    isPaused ? "Resume" : "Pause",
                    systemImage:
                        isPaused
                        ? "play.fill"
                        : "pause.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Text(
                "\(remainingText) remaining"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Timer

    // Starts the pacing timer for the exercise.
    private func startTimer() {

        stopTimer()

        timer = Timer.scheduledTimer(
            withTimeInterval: tickInterval,
            repeats: true
        ) { _ in

            Task {
                @MainActor in
                tick()
            }
        }
    }

    // Stops the pacing timer.
    private func stopTimer() {

        timer?.invalidate()
        timer = nil
    }

    // MARK: - Tick

    // Advances the exercise one tick: the phase elapsed time,
    // the total time, and any phase or completion transition.
    private func tick() {

        guard !isPaused, !isComplete else {
            return
        }

        phaseElapsed += tickInterval
        totalElapsed += tickInterval

        if totalElapsed >= totalDuration {
            finish()
        } else if phaseElapsed >= phase.duration {
            nextPhase()
        }
    }

    // MARK: - Next Phase

    // Moves to the next phase of the breath and re-paces the
    // circle's animation to match it.
    private func nextPhase() {

        let next: Phase

        switch phase {

        case .inhale:
            next = .hold

        case .hold:
            next = .exhale

        case .exhale:
            next = .inhale
        }

        phaseElapsed = 0
        phase = next

        applyAnimation(
            for: next
        )
    }

    // MARK: - Apply Animation

    // Animates the circle toward the new phase's resting size,
    // paced to the phase's own duration so the circle and the
    // breath stay in step.
    private func applyAnimation(
        for newPhase: Phase
    ) {

        let targetScale =
            newPhase == .exhale
            ? 0.45
            : 1.0

        withAnimation(
            .easeInOut(
                duration: newPhase.duration
            )
        ) {

            circleScale = targetScale
        }
    }

    // MARK: - Pause

    // Freezes or resumes the exercise exactly where it is.
    private func togglePause() {

        withAnimation {
            isPaused.toggle()
        }
    }

    // MARK: - Finish

    // Ends the exercise calmly when the full duration
    // has passed.
    private func finish() {

        stopTimer()

        withAnimation {
            isComplete = true
        }
    }

    // MARK: - Remaining Text

    // The exercise time remaining, shown as minutes:seconds.
    private var remainingText: String {

        let remainingSeconds = max(
            0,
            Int(totalDuration - totalElapsed)
        )

        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60

        return String(
            format: "%d:%02d",
            minutes,
            seconds
        )
    }
}
