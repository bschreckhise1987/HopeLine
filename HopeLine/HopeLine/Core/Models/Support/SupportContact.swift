//
//  SupportContact.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/9/26.
//

import Foundation

// One trusted person the user can reach from the urgent support
// screen, stored in the support_contacts table.
struct SupportContact: Codable, Identifiable {

    let id: UUID
    let userId: UUID
    let name: String
    let phone: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case phone
        case createdAt = "created_at"
    }
}
