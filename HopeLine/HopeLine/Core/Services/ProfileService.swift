//
//  ProfileService.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/28/26.
//

import Foundation
import Supabase

// Loads and saves the signed-in user's profile: display name,
// bio, recovery goal, and sobriety start date. The profile row
// is keyed by the same ID as the auth user, so upserts keep
// everything in sync with the account.
final class ProfileService {

    // MARK: - Properties

    // The shared Supabase client used for all profile queries.
    private let supabase = SupabaseManager.shared.client

    // The shared service instance (singleton pattern).
    static let shared = ProfileService()

    // Private so only the shared instance exists.
    private init() {}

    // MARK: - Fetch Profile

    // Returns the signed-in user's profile, or nil when they
    // don't have a row yet (for example, an account created
    // before profiles existed).
    func fetchProfile() async throws -> UserProfile? {

        let user =
            try await supabase.auth.user()

        let profiles: [UserProfile] = try await supabase
            .from("profiles")
            .select()
            .eq(
                "id",
                value: user.id
            )
            .limit(1)
            .execute()
            .value

        return profiles.first
    }

    // MARK: - Save Profile

    // Saves the profile fields for the signed-in user. The
    // row is upserted on the user's ID so it is created on
    // first save and updated after that.
    func saveProfile(
        displayName: String?,
        bio: String?,
        recoveryGoal: String?,
        sobrietyStartDate: String?
    ) async throws {

        let user =
            try await supabase.auth.user()

        struct ProfileUpdate: Encodable {

            let id: UUID
            let displayName: String?
            let bio: String?
            let recoveryGoal: String?
            let sobrietyStartDate: String?

            enum CodingKeys: String, CodingKey {

                case id
                case displayName = "display_name"
                case bio
                case recoveryGoal = "recovery_goal"
                case sobrietyStartDate = "sobriety_start_date"
            }
        }

        let update = ProfileUpdate(
            id: user.id,
            displayName:
                displayName?
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                    .nilIfEmpty,
            bio:
                bio?
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                    .nilIfEmpty,
            recoveryGoal:
                recoveryGoal?
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                    .nilIfEmpty,
            sobrietyStartDate: sobrietyStartDate
        )

        try await supabase
            .from("profiles")
            .upsert(update)
            .execute()
    }
}

// MARK: - User Profile Model

// One user's profile row from the profiles table.
struct UserProfile: Codable, Identifiable {

    let id: UUID
    let displayName: String?
    let bio: String?
    let recoveryGoal: String?
    let sobrietyStartDate: String?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {

        case id
        case displayName = "display_name"
        case bio
        case recoveryGoal = "recovery_goal"
        case sobrietyStartDate = "sobriety_start_date"
        case createdAt = "created_at"
    }
}

// MARK: - Empty String Helper

extension String {

    // Treats a blank string as nil so empty form fields clear
    // the value instead of saving invisible whitespace.
    var nilIfEmpty: String? {

        isEmpty ? nil : self
    }
}
