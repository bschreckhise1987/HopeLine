//
//  ResetPasswordView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/28/26.
//

import SwiftUI

// The second half of the password reset flow, shown after the
// user taps the reset link in their email. The link already
// signed them in; this screen collects and saves the new
// password, then returns them to the app.
struct ResetPasswordView: View {

    @EnvironmentObject var authManager: AuthManager

    // The new password fields.
    @State private var newPassword = ""
    @State private var confirmPassword = ""

    // Whether the password change is in flight.
    @State private var isResetting = false

    // True after the password is saved, so the screen can
    // switch to its confirmation state.
    @State private var isPasswordReset = false

    // An error message when the reset fails.
    @State private var errorMessage = ""


    // MARK: - Body

    var body: some View {

        NavigationStack {

            Form {

                if isPasswordReset {
                    resetSection
                } else {
                    newPasswordSection
                }
            }
            .navigationTitle(
                "New Password"
            )
            .navigationBarTitleDisplayMode(
                .inline
            )
            .toolbar {

                ToolbarItem(
                    placement: .cancellationAction
                ) {

                    if !isPasswordReset {

                        Button(
                            "Cancel"
                        ) {
                            authManager
                                .isResettingPassword = false
                        }
                    }
                }
            }
        }
        .interactiveDismissDisabled(
            !isPasswordReset && isResetting
        )
    }


    // MARK: - New Password Section

    // The new password fields and reset button.
    private var newPasswordSection: some View {

        Section(
            footer: Text(
                "Choose a new password for your HopeLine account. You stay signed in on this device."
            )
        ) {

            SecureField(
                "New Password",
                text: $newPassword
            )

            SecureField(
                "Confirm New Password",
                text: $confirmPassword
            )

            Button {
                resetPassword()
            } label: {
                HStack {

                    Spacer()

                    if isResetting {
                        ProgressView()
                    } else {
                        Text(
                            "Reset Password"
                        )
                    }

                    Spacer()
                }
            }
            .disabled(
                newPassword.isEmpty
                    || isResetting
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


    // MARK: - Reset Section

    // The confirmation shown after the password is saved.
    private var resetSection: some View {

        Section {

            VStack(
                alignment: .center,
                spacing: 12
            ) {

                Image(
                    systemName:
                        "checkmark.circle.fill"
                )
                .font(
                    .largeTitle
                )
                .foregroundStyle(
                    .green
                )

                Text(
                    "Password Updated"
                )
                .font(
                    .headline
                )

                Text(
                    "Your HopeLine password has been changed. You can continue using the app."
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

                Button(
                    "Done"
                ) {
                    authManager
                        .isResettingPassword = false
                }
                .buttonStyle(
                    .borderedProminent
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


    // MARK: - Reset Password

    private func resetPassword() {

        guard
            newPassword == confirmPassword
        else {
            errorMessage =
                "The new passwords don't match. Please try again."
            return
        }

        guard
            newPassword.count >= 6
        else {
            errorMessage =
                "Passwords need to be at least 6 characters."
            return
        }

        errorMessage = ""
        isResetting = true

        Task {

            do {
                try await authManager.updatePassword(
                    newPassword
                )

                newPassword = ""
                confirmPassword = ""

                isPasswordReset = true
            } catch {
                errorMessage =
                    error.localizedDescription
            }

            isResetting = false
        }
    }
}
