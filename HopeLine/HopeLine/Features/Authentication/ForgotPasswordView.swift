//
//  ForgotPasswordView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/28/26.
//

import SwiftUI

// The first half of the password reset flow: the user enters
// their email, and Supabase sends them a reset link. Tapping
// that link on their device opens HopeLine, signs them in,
// and shows the new password screen.
struct ForgotPasswordView: View {

    @EnvironmentObject var auth: AuthManager

    // The email address to send the reset link to.
    @State private var email = ""

    // Whether the reset request is in flight.
    @State private var isSending = false

    // True after the reset email is sent, so the screen can
    // switch to its confirmation state.
    @State private var isEmailSent = false

    // An error message when the request fails.
    @State private var errorMessage = ""


    // MARK: - Body

    var body: some View {

        Form {

            if isEmailSent {
                sentSection
            } else {
                requestSection
            }
        }
        .navigationTitle(
            "Forgot Password"
        )
        .navigationBarTitleDisplayMode(
            .inline
        )
    }


    // MARK: - Request Section

    // The email entry and send button.
    private var requestSection: some View {

        Section(
            footer: Text(
                "Enter the email you signed up with and HopeLine will send you a link to choose a new password."
            )
        ) {

            TextField(
                "Email",
                text: $email
            )
            .textInputAutocapitalization(
                .never
            )
            .keyboardType(
                .emailAddress
            )
            .autocorrectionDisabled()

            Button {
                sendResetLink()
            } label: {
                HStack {

                    Spacer()

                    if isSending {
                        ProgressView()
                    } else {
                        Text(
                            "Send Reset Link"
                        )
                    }

                    Spacer()
                }
            }
            .disabled(
                email.isEmpty
                    || isSending
            )

            if !errorMessage.isEmpty {

                Text(
                    errorMessage
                )
                .foregroundStyle(
                    .red
                )
            }
        }
    }


    // MARK: - Sent Section

    // The confirmation shown after the email is sent.
    private var sentSection: some View {

        Section {

            VStack(
                alignment: .center,
                spacing: 12
            ) {

                Image(
                    systemName:
                        "envelope.open.fill"
                )
                .font(
                    .largeTitle
                )
                .foregroundStyle(
                    .blue
                )

                Text(
                    "Check Your Email"
                )
                .font(
                    .headline
                )

                Text(
                    "If an account exists for \(email), a reset link is on its way. Tap the link on this device to choose a new password."
                )
                .font(
                    .subheadline
                )
                .foregroundStyle(
                    .secondary
                )
                .multilineTextAlignment(
                    .center
                )
            }
            .frame(
                maxWidth: .infinity
            )
            .padding(
                .vertical,
                12
            )
        }
    }


    // MARK: - Send Reset Link

    private func sendResetLink() {

        errorMessage = ""
        isSending = true

        Task {

            do {
                try await auth.resetPassword(
                    email: email
                )

                isEmailSent = true
            } catch {
                errorMessage =
                    error.localizedDescription
            }

            isSending = false
        }
    }
}
