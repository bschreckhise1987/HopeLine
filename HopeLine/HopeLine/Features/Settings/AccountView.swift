//
//  AccountView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/28/26.
//

import SwiftUI
import Supabase

// The account management screen: shows the signed-in email,
// edits the user's profile (display name, bio, recovery goal,
// sobriety start date), and changes the account password.
//
// The body is split into small section properties because one
// large expression takes too long for the compiler to
// type-check.
struct AccountView: View {

    // MARK: - Account State

    @EnvironmentObject var authManager: AuthManager

    // The signed-in user's email, loaded from the session.
    @State private var email: String?

    // Whether the profile is still loading.
    @State private var isLoading = true

    // The editable profile fields.
    @State private var displayName = ""
    @State private var bio = ""
    @State private var recoveryGoal = ""

    // Whether the user tracks a sobriety start date, and
    // the date itself.
    @State private var tracksSobrietyDate = false
    @State private var sobrietyDate = Date()

    // Whether a profile save is in flight.
    @State private var isSaving = false

    // Confirmation and error state for saving.
    @State private var showSavedConfirmation = false
    @State private var showProfileError = false
    @State private var profileErrorMessage: String?

    // MARK: - Change Password State

    // The new password fields for changing the password.
    @State private var newPassword = ""
    @State private var confirmPassword = ""

    // Whether a password change is in flight.
    @State private var isChangingPassword = false

    // Confirmation and error state for the password change.
    @State private var showPasswordConfirmation = false
    @State private var showPasswordError = false
    @State private var passwordErrorMessage: String?

    // Uses the shared service instance —
    // ProfileService has a private initializer
    // (singleton pattern).
    private let profileService = ProfileService.shared

    // Converts between the profile's YYYY-MM-DD string and
    // the DatePicker's Date.
    private static let dayFormatter: DateFormatter = {

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()


    // MARK: - Body

    var body: some View {
        passwordAlerts
    }

    // The password alerts, layered on top of the
    // profile alerts.
    private var passwordAlerts: some View {

        profileAlerts
            .alert(
                "Password Updated",
                isPresented: $showPasswordConfirmation
            ) {

                Button(
                    "OK",
                    role: .cancel
                ) { }
            } message: {

                Text(
                    "Your password has been changed."
                )
            }
            .alert(
                "Couldn't Change Password",
                isPresented: $showPasswordError
            ) {

                Button(
                    "OK",
                    role: .cancel
                ) { }
            } message: {

                Text(
                    passwordErrorMessage ??
                        "Something went wrong. Please try again."
                )
            }
    }

    // The profile alerts, layered on top of the form.
    private var profileAlerts: some View {

        form
            .alert(
                "Changes Saved",
                isPresented: $showSavedConfirmation
            ) {

                Button(
                    "OK",
                    role: .cancel
                ) { }
            } message: {

                Text(
                    "Your profile has been saved."
                )
            }
            .alert(
                "Couldn't Save Profile",
                isPresented: $showProfileError
            ) {

                Button(
                    "OK",
                    role: .cancel
                ) { }
            } message: {

                Text(
                    profileErrorMessage ??
                        "Something went wrong. Please try again."
                )
            }
    }

    // The form itself with its navigation setup.
    private var form: some View {

        Form {

            accountSection

            profileSection

            saveSection

            passwordSection
        }
        .navigationTitle(
            "Account"
        )
        .navigationBarTitleDisplayMode(
            .inline
        )
        .task {
            await loadAccount()
        }
    }


    // MARK: - Account Section

    // The read-only email row and loading indicator.
    private var accountSection: some View {

        Section(
            "Your Account"
        ) {

            LabeledContent(
                "Email"
            ) {

                Text(
                    email ?? "Not available"
                )
                .foregroundStyle(
                    .secondary
                )
                .textSelection(
                    .enabled
                )
            }

            if isLoading {

                HStack {

                    Spacer()

                    ProgressView(
                        "Loading your profile..."
                    )

                    Spacer()
                }
                .padding(
                    .vertical,
                    8
                )
            }
        }
    }


    // MARK: - Profile Section

    // The editable profile fields.
    private var profileSection: some View {

        Section {

            TextField(
                "Display Name",
                text: $displayName
            )

            TextField(
                "Bio",
                text: $bio
            )

            TextField(
                "Recovery Goal",
                text: $recoveryGoal
            )

            Toggle(
                "I track my sobriety date",
                isOn: $tracksSobrietyDate
            )

            if tracksSobrietyDate {

                DatePicker(
                    "Sobriety Date",
                    selection: $sobrietyDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
            }
        } header: {

            Text(
                "Your Profile"
            )
        } footer: {

            Text(
                "Your display name is how HopeLine greets you. Your bio, recovery goal, and sobriety date stay private to your account."
            )
        }
    }


    // MARK: - Save Section

    // The Save Changes button.
    private var saveSection: some View {

        Section {

            Button {

                Task {
                    await saveProfile()
                }
            } label: {

                HStack {

                    Spacer()

                    if isSaving {
                        ProgressView()
                    } else {
                        Text(
                            "Save Changes"
                        )
                    }

                    Spacer()
                }
            }
            .disabled(
                isLoading || isSaving
            )
        }
    }


    // MARK: - Change Password Section

    // The new password fields and update button.
    private var passwordSection: some View {

        Section {

            SecureField(
                "New Password",
                text: $newPassword
            )

            SecureField(
                "Confirm New Password",
                text: $confirmPassword
            )

            Button {

                Task {
                    await changePassword()
                }
            } label: {

                HStack {

                    Spacer()

                    if isChangingPassword {
                        ProgressView()
                    } else {
                        Text(
                            "Update Password"
                        )
                    }

                    Spacer()
                }
            }
            .disabled(
                newPassword.isEmpty
                    || isChangingPassword
            )
        } header: {

            Text(
                "Change Password"
            )
        } footer: {

            Text(
                "Choose a new password for signing into HopeLine. You stay signed in on this device."
            )
        }
    }


    // MARK: - Load Account

    // Loads the signed-in email and profile. A missing profile
    // simply starts the form empty.
    private func loadAccount() async {

        do {

            let user =
                try await SupabaseManager
                    .shared
                    .client
                    .auth
                    .user()

            email = user.email

            if
                let profile =
                    try await profileService
                        .fetchProfile() {

                displayName =
                    profile.displayName ?? ""

                bio =
                    profile.bio ?? ""

                recoveryGoal =
                    profile.recoveryGoal ?? ""

                if
                    let dateString =
                        profile.sobrietyStartDate,
                    let date =
                        Self.dayFormatter
                            .date(
                                from: dateString
                            ) {

                    tracksSobrietyDate = true
                    sobrietyDate = date
                }
            }
        }

        catch {

            // Loading is best effort: the email row
            // shows "Not available" and the form starts
            // empty if the read fails.
        }

        isLoading = false
    }

    // MARK: - Save Profile

    private func saveProfile() async {

        isSaving = true

        do {

            try await profileService.saveProfile(
                displayName: displayName,
                bio: bio,
                recoveryGoal: recoveryGoal,
                sobrietyStartDate:
                    tracksSobrietyDate
                    ? Self.dayFormatter
                        .string(
                            from: sobrietyDate
                        )
                    : nil
            )

            showSavedConfirmation = true
        }

        catch {

            if error is AuthError {
                profileErrorMessage =
                    "Sign in to manage your account."
            } else {
                profileErrorMessage =
                    "HopeLine couldn't save your profile. Check your internet connection and try again."
            }

            showProfileError = true
        }

        isSaving = false
    }

    // MARK: - Change Password

    private func changePassword() async {

        guard
            newPassword == confirmPassword
        else {
            passwordErrorMessage =
                "The new passwords don't match. Please try again."
            showPasswordError = true
            return
        }

        guard
            newPassword.count >= 6
        else {
            passwordErrorMessage =
                "Passwords need to be at least 6 characters."
            showPasswordError = true
            return
        }

        isChangingPassword = true

        do {

            try await authManager.updatePassword(
                newPassword
            )

            newPassword = ""
            confirmPassword = ""

            showPasswordConfirmation = true
        }

        catch {

            passwordErrorMessage =
                error.localizedDescription
            showPasswordError = true
        }

        isChangingPassword = false
    }
}
