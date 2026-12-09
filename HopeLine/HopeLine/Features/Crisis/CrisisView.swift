//
//  CrisisView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/25/26.
//

import SwiftUI

// The crisis support screen behind the I Need Help button.
// Offers dial-ready national hotlines, a shortcut to the
// meeting finder, and grounding content for hard moments.
struct CrisisView: View {

    // Opens phone and message links.
    @Environment(\.openURL) private var openURL

    // The user's trusted-person contacts (CSBS-62).
    @State private var contacts: [SupportContact] = []

    // Presents the new-contact sheet.
    @State private var showAddContactSheet = false

    // The contact awaiting delete confirmation.
    @State private var contactPendingDelete: SupportContact?

    // An error message shown in the contacts section when
    // loading, adding, or removing a contact fails.
    @State private var contactErrorMessage: String?

    // Loads and updates the user's trusted contacts.
    private let supportContactService = SupportContactService.shared

    // MARK: - Body

    var body: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 20) {

                // MARK: Header

                VStack(alignment: .leading, spacing: 8) {

                    Text("You Are Not Alone")
                        .font(.title)
                        .fontWeight(.bold)

                    Text(
                        "If you are in crisis right now, reach out. Help is available at any hour, and reaching out is a sign of strength."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                // MARK: Immediate Help

                VStack(alignment: .leading, spacing: 16) {

                    Label(
                        "Immediate Help",
                        systemImage:
                            "phone.fill"
                    )
                    .font(.headline)

                    hotlineRow(
                        name: "988 Suicide & Crisis Lifeline",
                        detail: "Call or text 988 — free, 24/7",
                        icon: "heart.fill",
                        iconColor: .red,
                        url: URL(
                            string: "tel:988"
                        )!
                    )

                    hotlineRow(
                        name: "Crisis Text Line",
                        detail: "Text HOME to 741741",
                        icon: "message.fill",
                        iconColor: .blue,
                        url: URL(
                            string: "sms:741741&body=HOME"
                        )!
                    )

                    hotlineRow(
                        name: "SAMHSA National Helpline",
                        detail: "1-800-662-4357 — treatment referral, 24/7",
                        icon: "cross.case.fill",
                        iconColor: .green,
                        url: URL(
                            string: "tel:18006624357"
                        )!
                    )
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

                // MARK: Reach Someone You Trust

                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "Reach Someone You Trust",
                        systemImage:
                            "person.crop.circle.fill.badge.checkmark"
                    )
                    .font(.headline)

                    Text(
                        "Sometimes the right person is someone who already knows you. The message is already written — one tap to send it."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    // The pre-written message, shown as a quote.
                    Text(
                        "I'm having a hard time. Can you stay with me or call me?"
                    )
                    .font(.body)
                    .padding(12)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .background(
                        Color.blue.opacity(0.08)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 10)
                    )

                    if contacts.isEmpty {

                        Text(
                            "You haven't added a trusted person yet."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    } else {

                        ForEach(contacts) { contact in

                            TrustedContactRow(
                                contact: contact,
                                onRequestDelete: {

                                    contactPendingDelete = contact
                                }
                            )
                        }
                    }

                    if let contactErrorMessage = contactErrorMessage {

                        Text(contactErrorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button {
                        showAddContactSheet = true
                    } label: {

                        Label(
                            "Add a Trusted Contact",
                            systemImage:
                                "plus.circle.fill"
                        )
                        .frame(
                            maxWidth: .infinity
                        )
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )
                .sheet(isPresented: $showAddContactSheet) {

                    AddSupportContactSheet { name, phone in

                        Task {
                            await addContact(
                                name: name,
                                phone: phone
                            )
                        }
                    }
                }
                .confirmationDialog(
                    "Remove \(contactPendingDelete?.name ?? "this contact")?",
                    isPresented: Binding(
                        get: {
                            contactPendingDelete != nil
                        },
                        set: { stillShowing in

                            if !stillShowing {
                                contactPendingDelete = nil
                            }
                        }
                    ),
                    titleVisibility: .visible
                ) {

                    Button(
                        "Remove Contact",
                        role: .destructive
                    ) {

                        if let contact = contactPendingDelete {
                            Task {
                                await deleteContact(contact)
                            }
                        }

                        contactPendingDelete = nil
                    }

                    Button(
                        "Keep Contact",
                        role: .cancel
                    ) {}
                }

                // MARK: Find a Meeting

                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "Find a Meeting Now",
                        systemImage:
                            "person.3.fill"
                    )
                    .font(.headline)

                    Text(
                        "Being around people who understand can make a difference. Search recovery meetings near you."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    NavigationLink {

                        MeetingsView()

                    } label: {

                        Label(
                            "Open the Meeting Finder",
                            systemImage:
                                "magnifyingglass"
                        )
                        .frame(
                            maxWidth: .infinity
                        )
                    }
                    .buttonStyle(
                        .borderedProminent
                    )
                    .controlSize(.large)
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

                // MARK: Grounding

                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "Ground Yourself",
                        systemImage:
                            "leaf.fill"
                    )
                    .font(.headline)

                    Text(
                        "When everything feels like too much, grounding can bring you back to this moment. Look around and name:"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 8) {

                        groundingStep(
                            number: "5",
                            text: "things you can see"
                        )

                        groundingStep(
                            number: "4",
                            text: "things you can touch"
                        )

                        groundingStep(
                            number: "3",
                            text: "things you can hear"
                        )

                        groundingStep(
                            number: "2",
                            text: "things you can smell"
                        )

                        groundingStep(
                            number: "1",
                            text: "thing you can taste"
                        )
                    }
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

                // MARK: Encouragement

                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "One Moment at a Time",
                        systemImage:
                            "tortoise.fill"
                    )
                    .font(.headline)

                    Text(
                        "You don't have to get through everything right now. You only have to get through this moment. Breathe. You have done hard things before, and you don't have to do them alone."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding()
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )
            }
            .padding()
        }
        .navigationTitle(
            "I Need Help"
        )
        .navigationBarTitleDisplayMode(
            .inline
        )
        .task {
            await loadContacts()
        }
    }

    // MARK: - Load Contacts

    // Loads the user's trusted contacts. A failure shows an
    // error message in the section instead of an empty list.
    private func loadContacts() async {

        do {
            contacts = try await supportContactService
                .fetchContacts()
        } catch {
            contactErrorMessage = "We couldn't load your contacts."
        }
    }

    // MARK: - Add Contact

    // Saves a new trusted contact and refreshes the list.
    private func addContact(
        name: String,
        phone: String
    ) async {

        do {
            try await supportContactService
                .addContact(
                    name: name,
                    phone: phone
                )

            contactErrorMessage = nil
            await loadContacts()
        } catch {
            contactErrorMessage = "We couldn't save that contact. Please try again."
        }
    }

    // MARK: - Delete Contact

    // Removes a trusted contact and refreshes the list.
    private func deleteContact(
        _ contact: SupportContact
    ) async {

        do {
            try await supportContactService
                .deleteContact(id: contact.id)

            contactErrorMessage = nil
            await loadContacts()
        } catch {
            contactErrorMessage = "We couldn't remove that contact. Please try again."
        }
    }

    // MARK: - Hotline Row

    // One tappable hotline row. Tapping opens the
    // phone or messages app ready to connect.
    private func hotlineRow(
        name: String,
        detail: String,
        icon: String,
        iconColor: Color,
        url: URL
    ) -> some View {

        Button {

            openURL(url)

        } label: {

            HStack(spacing: 14) {

                Image(
                    systemName: icon
                )
                .foregroundStyle(iconColor)
                .frame(width: 28)

                VStack(
                    alignment: .leading,
                    spacing: 2
                ) {

                    Text(name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(
                    systemName:
                        "arrow.up.right"
                )
                .font(.caption)
                .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Grounding Step

    // One numbered line of the 5-4-3-2-1 technique.
    private func groundingStep(
        number: String,
        text: String
    ) -> some View {

        HStack(spacing: 10) {

            Text(number)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.blue)
                .frame(width: 22)

            Text(text)
                .font(.subheadline)
        }
    }
}

// MARK: - Trusted Contact Row

// One trusted contact in the urgent support list, with call,
// message, and remove actions. Message opens the Messages app
// with the pre-written text; Call opens the dialer.
private struct TrustedContactRow: View {

    // Opens phone and message links.
    @Environment(\.openURL) private var openURL

    let contact: SupportContact

    // Requests delete confirmation for this contact.
    let onRequestDelete: () -> Void

    // The pre-written message shared by every contact.
    private static let messageTemplate =
        "I'm having a hard time. Can you stay with me or call me?"

    var body: some View {

        HStack(spacing: 12) {

            Image(
                systemName: "person.crop.circle.fill"
            )
            .font(.title2)
            .foregroundStyle(.blue)

            VStack(
                alignment: .leading,
                spacing: 2
            ) {

                Text(contact.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(contact.phone)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                openMessage()
            } label: {
                Image(
                    systemName: "message.fill"
                )
            }
            .buttonStyle(.bordered)

            Button {
                openCall()
            } label: {
                Image(
                    systemName: "phone.fill"
                )
            }
            .buttonStyle(.borderedProminent)

            Button {
                onRequestDelete()
            } label: {
                Image(
                    systemName: "trash"
                )
                .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Actions

    // Opens the Messages app with the pre-written
    // message to this contact.
    private func openMessage() {

        if let url = messageURL {
            openURL(url)
        }
    }

    // Opens the dialer to this contact.
    private func openCall() {

        if let url = callURL {
            openURL(url)
        }
    }

    // MARK: - Links

    // The sms link with the template pre-filled, using only
    // the digits of the stored phone number.
    private var messageURL: URL? {

        let digits = contact.phone.filter {
            $0.isNumber || $0 == "+"
        }

        guard !digits.isEmpty else {
            return nil
        }

        let encodedBody = Self.messageTemplate
            .addingPercentEncoding(
                withAllowedCharacters: .urlQueryAllowed
            )

        guard let encodedBody else {
            return nil
        }

        return URL(
            string: "sms:\(digits)&body=\(encodedBody)"
        )
    }

    // The tel link using only the digits of the
    // stored phone number.
    private var callURL: URL? {

        let digits = contact.phone.filter {
            $0.isNumber || $0 == "+"
        }

        guard !digits.isEmpty else {
            return nil
        }

        return URL(
            string: "tel:\(digits)"
        )
    }
}

// MARK: - Add Support Contact Sheet

// The form for adding a trusted contact: a name and a phone
// number. Save is disabled until both are filled in.
private struct AddSupportContactSheet: View {

    // Dismisses the sheet after saving.
    @Environment(\.dismiss) private var dismiss

    // Called with the new contact's name and phone.
    let onSave: (String, String) -> Void

    // The name being entered.
    @State private var name = ""

    // The phone number being entered.
    @State private var phone = ""

    // True when both fields have text worth saving.
    private var canSave: Bool {

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedPhone = phone.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return !trimmedName.isEmpty
            && !trimmedPhone.isEmpty
    }

    var body: some View {

        NavigationStack {

            Form {

                Section {

                    TextField(
                        "Name",
                        text: $name
                    )

                    TextField(
                        "Phone Number",
                        text: $phone
                    )
                    .keyboardType(.phonePad)
                } footer: {
                    Text(
                        "Your contact is saved to your account and only you can see it."
                    )
                }

                Section {

                    Button("Save Contact") {

                        dismiss()

                        onSave(name, phone)
                    }
                    .disabled(!canSave)
                }
            }
            .navigationTitle("New Trusted Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(
                    placement: .cancellationAction
                ) {

                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
