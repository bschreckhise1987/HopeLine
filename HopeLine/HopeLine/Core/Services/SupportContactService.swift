//
//  SupportContactService.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/9/26.
//

import Foundation
import Supabase

// Saves and loads the user's trusted-person support contacts in
// Supabase. Accessed as SupportContactService.shared — use the
// singleton, never init one directly. Row-level security on the
// support_contacts table keeps every user to their own rows.
final class SupportContactService {

    // MARK: - Singleton

    static let shared = SupportContactService()

    private init() {}

    // MARK: - Properties

    // The shared Supabase client used for all contact queries.
    private let supabase = SupabaseManager.shared.client

    // MARK: - Fetch Contacts

    // Loads the signed-in user's trusted contacts, oldest first.
    func fetchContacts() async throws -> [SupportContact] {

        let userId = try await supabase.auth.user().id

        let contacts: [SupportContact] = try await supabase
            .from("support_contacts")
            .select()
            .eq(
                "user_id",
                value: userId
            )
            .order(
                "created_at",
                ascending: true
            )
            .execute()
            .value

        return contacts
    }

    // MARK: - Add Contact

    // Saves a new trusted contact after trimming and validating
    // the name and phone number.
    func addContact(
        name: String,
        phone: String
    ) async throws {

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedPhone = phone.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedName.isEmpty, !trimmedPhone.isEmpty else {
            throw SupportContactError.emptyContact
        }

        let userId = try await supabase.auth.user().id

        let newContact = NewSupportContact(
            userId: userId,
            name: trimmedName,
            phone: trimmedPhone
        )

        try await supabase
            .from("support_contacts")
            .insert(newContact)
            .execute()
    }

    // MARK: - Delete Contact

    // Removes one of the user's trusted contacts by id.
    func deleteContact(id: UUID) async throws {

        try await supabase
            .from("support_contacts")
            .delete()
            .eq(
                "id",
                value: id
            )
            .execute()
    }
}

// MARK: - New Support Contact

// The insert shape for a new support_contacts row. CodingKeys
// map to the database's snake_case column names.
private struct NewSupportContact: Encodable {

    let userId: UUID
    let name: String
    let phone: String

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case name
        case phone
    }
}

// MARK: - Support Contact Error

// Validation errors for saving a contact.
enum SupportContactError: LocalizedError {

    case emptyContact

    var errorDescription: String? {

        switch self {

        case .emptyContact:
            return "Please enter a name and a phone number."
        }
    }
}
