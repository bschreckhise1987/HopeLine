//
//  CheckInGoalStore.swift
//  HopeLine
//

//  Created by StalkyTwig1987 on 12/15/26.
//

import Foundation
import Combine
import SwiftUI

// Shared, observable check-in goal state: the user's saved
// check-in count and their personal goal. Home and Progress both
// read this store to draw the goal ring, and the check-in screen
// notifies it the moment a check-in saves so the ring updates
// immediately. The goal persists in UserDefaults so it survives
// restarts.
@MainActor
final class CheckInGoalStore: ObservableObject {

    // MARK: - Published State

    // The signed-in user's total saved check-ins.
    @Published private(set) var checkInCount = 0

    // The user's personal goal. Default 30 until changed.
    @Published private(set) var goal = 30

    // True while the count is being fetched.
    @Published private(set) var isLoading = false

    // MARK: - Constants

    // The shared store both screens observe.
    static let shared = CheckInGoalStore()

    // The UserDefaults key the goal is saved under.
    private static let goalKey = "check-in-goal"

    // The goal before the user ever changes it.
    private static let defaultGoal = 30

    // Reads the saved goal, if any, when the store is created.
    private init() {

        let savedGoal = UserDefaults.standard.integer(
            forKey: Self.goalKey
        )

        goal =
            savedGoal > 0
            ? savedGoal
            : Self.defaultGoal
    }

    // MARK: - Load

    // Loads the signed-in user's check-in count from the
    // database. A failure quietly keeps the last-known count so
    // the ring never blanks out on a bad connection.
    func load() async {

        guard !isLoading else {
            return
        }

        isLoading = true

        if
            let count = try? await MoodService()
                .fetchCheckInCount() {

            checkInCount = count
        }

        isLoading = false
    }

    // MARK: - Check-In Saved

    // Called the moment a check-in saves so the ring updates
    // without waiting for the next database load.
    func handleCheckInSaved() {

        checkInCount += 1
    }

    // MARK: - Set Goal

    // Changes the goal (clamped to 1–365) and persists it so it
    // survives restarts.
    func setGoal(
        _ newGoal: Int
    ) {

        let clampedGoal =
            min(
                max(newGoal, 1),
                365
            )

        goal = clampedGoal

        UserDefaults.standard.set(
            clampedGoal,
            forKey: Self.goalKey
        )
    }
}
