//
//  ExerciseSessions.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/13/26.
//

import SwiftUI
import Combine

// Progress holders for the coping exercises. The Coping Tools hub
// owns one session per exercise and passes it in, so progress
// survives leaving and returning — pausing truly pauses. Sessions
// live in memory only: nothing is saved to the database, and
// progress resets when the exercise is completed or the app
// restarts.

// MARK: - Grounding Session

// Where the user is in the 5-4-3-2-1 exercise.
final class GroundingSession: ObservableObject {

    // The step the user is on, 0 through 4.
    @Published var currentStepIndex = 0

    // True after the final step's Finish tap.
    @Published var isComplete = false

    // Clears the session so the next run starts fresh.
    func reset() {

        currentStepIndex = 0
        isComplete = false
    }
}

// MARK: - Breathing Phase

// One breath, in three phases. Each phase's duration paces both
// the animation and the label shown to the user.
enum BreathingPhase {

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

// MARK: - Breathing Session

// Where the user is in the gentle breathing exercise.
final class BreathingSession: ObservableObject {

    // The phase currently running.
    @Published var phase: BreathingPhase = .inhale

    // How long the current phase has been running.
    @Published var phaseElapsed: TimeInterval = 0

    // How long the whole exercise has run.
    @Published var totalElapsed: TimeInterval = 0

    // True when the user has paused the exercise.
    @Published var isPaused = false

    // True when the exercise has finished its full duration.
    @Published var isComplete = false

    // Clears the session so the next run starts fresh.
    func reset() {

        phase = .inhale
        phaseElapsed = 0
        totalElapsed = 0
        isPaused = false
        isComplete = false
    }
}
