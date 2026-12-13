//
//  GroundingView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/11/26.
//

import SwiftUI

// The 5-4-3-2-1 grounding exercise (CSBS-56): five single-sense
// steps — sight, feel, hear, smell, taste — one at a time, with a
// step counter, Next and Skip controls, and a pause-and-return
// option available on every step. No sign-in, no data, no timers —
// the user sets the pace.
struct GroundingView: View {

    // MARK: - Environment

    // Dismisses back to the Coping Tools hub.
    @Environment(\.dismiss) private var dismiss

    // MARK: - Session

    // Progress in the exercise, owned by the Coping Tools hub so
    // it survives leaving and returning to this screen.
    @ObservedObject var session: GroundingSession

    init(session: GroundingSession) {
        self.session = session
    }

    // MARK: - Steps

    // The five grounding steps in order. thingsYouCan powers both
    // the headline sentence and the Next button's label.
    private let steps: [GroundingStep] = [
        GroundingStep(
            sense: "Sight",
            count: 5,
            thingsYouCan: "see",
            instruction: "A window, a shape, a color… Name each one quietly or out loud.",
            icon: "eye.fill"
        ),
        GroundingStep(
            sense: "Feel",
            count: 4,
            thingsYouCan: "feel",
            instruction: "Your feet on the floor, the chair behind you, the air on your skin… Let your attention rest on each one.",
            icon: "hand.tap.fill"
        ),
        GroundingStep(
            sense: "Hear",
            count: 3,
            thingsYouCan: "hear",
            instruction: "A sound nearby, a sound far away, or the quiet between them.",
            icon: "speaker.wave.2.fill"
        ),
        GroundingStep(
            sense: "Smell",
            count: 2,
            thingsYouCan: "smell",
            instruction: "If nothing comes to mind, that's okay too — just breathe.",
            icon: "flower.fill"
        ),
        GroundingStep(
            sense: "Taste",
            count: 1,
            thingsYouCan: "taste",
            instruction: "A sip of water counts.",
            icon: "mouth.fill"
        )
    ]

    // MARK: - Body

    var body: some View {

        VStack(spacing: 24) {

            // MARK: Header

            VStack(spacing: 8) {

                Text("5-4-3-2-1 Grounding")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(
                    "Come back to this moment. Feel your feet on the floor. Notice your surroundings, without judgment."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            Spacer()

            // MARK: Step or Completion

            if session.isComplete {

                completionView
                    .transition(
                        .opacity
                    )
            } else {

                stepView(
                    for: steps[session.currentStepIndex]
                )
                .id(session.currentStepIndex)
                .transition(
                    .asymmetric(
                        insertion: .move(
                            edge: .trailing
                        )
                        .combined(with: .opacity),
                        removal: .move(
                            edge: .leading
                        )
                        .combined(with: .opacity)
                    )
                )
            }

            Spacer()

            // MARK: Controls

            if session.isComplete {

                Button("Done") {

                    session.reset()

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
        .navigationTitle("Grounding")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Step View

    // One grounding step: the step counter, the sense icon, and
    // the instruction in the prototype's voice.
    private func stepView(
        for step: GroundingStep
    ) -> some View {

        VStack(spacing: 20) {

            Text(
                "Step \(session.currentStepIndex + 1) of \(steps.count)"
            )
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)

            Image(systemName: step.icon)
                .font(.system(size: 44))
                .foregroundStyle(.blue)
                .frame(
                    width: 100,
                    height: 100
                )
                .background(
                    Color.blue.opacity(0.12)
                )
                .clipShape(
                    Circle()
                )

            Text(step.sense)
                .font(.title)
                .fontWeight(.bold)

            Text(
                "Notice \(step.count) \(step.count == 1 ? "thing" : "things") you can \(step.thingsYouCan)."
            )
            .font(.headline)

            Text(step.instruction)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
    }

    // MARK: - Completion View

    // Shown after the fifth step: a gentle close with no scoring.
    private var completionView: some View {

        VStack(spacing: 20) {

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)

            Text("You're here.")
                .font(.title)
                .fontWeight(.bold)

            Text(
                "Welcome back to this moment. Take your time returning to your day."
            )
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }

    // MARK: - Controls

    // The Next and Skip controls plus the pause-and-return
    // option, available on every step.
    private var controlsView: some View {

        VStack(spacing: 12) {

            Button {
                advance()
            } label: {

                Text(nextButtonLabel)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button("Skip this step") {
                advance()
            }
            .buttonStyle(.bordered)

            Button("Pause and return to tools") {
                dismiss()
            }
            .buttonStyle(.plain)
            .font(.subheadline)
        }
    }

    // MARK: - Advance

    // Moves to the next step, or to the completion state from
    // the final step. Skip takes the same path on purpose —
    // moving past a sense carries no judgment.
    private func advance() {

        withAnimation(
            .easeInOut(duration: 0.4)
        ) {

            if session.currentStepIndex < steps.count - 1 {
                session.currentStepIndex += 1
            } else {
                session.isComplete = true
            }
        }
    }

    // MARK: - Next Button Label

    // Names what's coming ("Next: 4 things you can feel") so
    // the user always knows the next small step.
    private var nextButtonLabel: String {

        if session.currentStepIndex == steps.count - 1 {
            return "Finish"
        }

        let nextStep = steps[session.currentStepIndex + 1]

        let noun =
            nextStep.count == 1
            ? "thing"
            : "things"

        return "Next: \(nextStep.count) \(noun) you can \(nextStep.thingsYouCan)"
    }
}

// MARK: - Grounding Step

// One grounding step: the sense, how many things to notice, the
// verb for building sentences, the instruction, and its icon.
private struct GroundingStep {

    let sense: String
    let count: Int
    let thingsYouCan: String
    let instruction: String
    let icon: String
}
