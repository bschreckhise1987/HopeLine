//
//  CopingToolsView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 12/8/26.
//

import SwiftUI

// The Coping Tools hub (CSBS-55): a searchable list of the app's coping
// tools with short descriptions and time estimates. Tapping an available
// row opens the tool's exercise or the existing feature it links to.
// Tools whose exercises are not built yet (grounding, breathing, and
// supportive prompts) appear with a Coming Soon tag until their
// stories ship.
struct CopingToolsView: View {

    // MARK: - State

    // The text typed into the search field. The tool list filters
    // by tool title and description as it changes.
    @State private var searchText = ""

    // Exercise progress, owned here so it survives leaving and
    // returning to an exercise. Pausing truly pauses.
    @StateObject private var groundingSession = GroundingSession()

    @StateObject private var breathingSession = BreathingSession()

    // MARK: - Tools

    // Every coping tool shown in the hub. Future stories (CSBS-56
    // grounding, CSBS-57 breathing, CSBS-58 prompts) flip their
    // rows to available and set real destinations here.
    private let tools: [CopingTool] = [
        CopingTool(
            id: "grounding",
            title: "5-4-3-2-1 Grounding",
            description: "Return to the present, one sense at a time.",
            timeEstimate: "3-5 min",
            icon: "eye.fill",
            destination: .grounding
        ),
        CopingTool(
            id: "breathing",
            title: "Gentle Breathing",
            description: "Slow down at your own pace.",
            timeEstimate: "2 min",
            icon: "lungs.fill",
            destination: .breathing
        ),
        CopingTool(
            id: "journal",
            title: "Journal a Small Step",
            description: "Make room for what you feel.",
            timeEstimate: "Any pace",
            icon: "book.closed.fill",
            destination: .journal
        ),
        CopingTool(
            id: "scripture",
            title: "Daily Scripture & Prayer",
            description: "Read today's verse, prayer, and reflection.",
            timeEstimate: "2 min",
            icon: "cross.fill",
            destination: .scripture
        ),
        CopingTool(
            id: "prompts",
            title: "Recovery, One Day at a Time",
            description: "Supportive prompts for difficult days.",
            timeEstimate: "1 min",
            icon: "sun.max.fill",
            destination: .prompts
        )
    ]

    // MARK: - Filtered Tools

    // The tools shown for the current search text. An empty search
    // shows every tool; otherwise a tool appears when its title or
    // description contains the typed text.
    private var filteredTools: [CopingTool] {

        let trimmedSearchText = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedSearchText.isEmpty else {
            return tools
        }

        return tools.filter { tool in
            tool.title.localizedCaseInsensitiveContains(
                trimmedSearchText
            )
            || tool.description.localizedCaseInsensitiveContains(
                trimmedSearchText
            )
        }
    }

    // MARK: - Body

    var body: some View {
        List {
            Section {
                ForEach(filteredTools) { tool in
                    if tool.isAvailable {
                        NavigationLink {
                            destinationView(
                                for: tool.destination
                            )
                        } label: {
                            CopingToolRow(tool: tool)
                        }
                    } else {

                        // The exercise is not built yet, so the
                        // row stays informational and shows a
                        // Coming Soon tag instead of a chevron.
                        CopingToolRow(tool: tool)
                    }
                }
            } header: {
                Text("A little support for right now")
            } footer: {
                Text("Pause, take a breath, and choose one small step. There's no need to do it all.")
            }
        }
        .navigationTitle("Coping Tools")
        .toolbar {

            ToolbarItem(
                placement: .topBarTrailing
            ) {

                GetHelpToolbarItem()
            }
        }
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(
                displayMode: .always
            ),
            prompt: "Search tools and resources"
        )
        .overlay {
            if filteredTools.isEmpty {
                emptyStateView
            }
        }
    }

    // MARK: - Destination View

    // Maps a tool's destination to the screen it opens. New
    // exercises add their cases here when their stories ship.
    @ViewBuilder
    private func destinationView(
        for destination: CopingToolDestination
    ) -> some View {
        switch destination {
        case .journal:
            JournalView()
        case .scripture:
            ScriptureView()
        case .grounding:
            GroundingView(
                session: groundingSession
            )
        case .breathing:
            BreathingView(
                session: breathingSession
            )
        case .prompts:
            SupportivePromptsView()
        case .comingSoon:

            // Never shown — unavailable rows are not
            // NavigationLinks.
            EmptyView()
        }
    }

    // MARK: - Empty State

    // Shown when the search text matches no tools.
    private var emptyStateView: some View {
        VStack(spacing: 8) {

            Image(systemName: "magnifyingglass")
                .font(.title)
                .foregroundStyle(.secondary)

            Text("No tools match your search.")
                .font(.headline)

            Text("Try a different word, or clear the search.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }
}

// MARK: - Coping Tool Destination

// Where a coping tool row navigates. Exercises that are not built
// yet stay in the comingSoon case until their stories ship.
private enum CopingToolDestination {

    case journal
    case scripture
    case grounding
    case breathing
    case prompts
    case comingSoon
}

// MARK: - Coping Tool

// One row in the Coping Tools list: its identity, title, description,
// time estimate, icon, and destination.
private struct CopingTool: Identifiable {

    let id: String
    let title: String
    let description: String
    let timeEstimate: String
    let icon: String
    let destination: CopingToolDestination

    // A tool is available when its destination is a real screen
    // rather than the comingSoon placeholder.
    var isAvailable: Bool {
        destination != .comingSoon
    }
}

// MARK: - Coping Tool Row

// One row in the Coping Tools list: icon, title, description, and a
// time estimate. Unavailable tools show a Coming Soon tag instead.
private struct CopingToolRow: View {

    let tool: CopingTool

    var body: some View {
        HStack(spacing: 14) {

            Image(systemName: tool.icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(
                    width: 44,
                    height: 44
                )
                .background(
                    Color.blue.opacity(0.12)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 10)
                )

            VStack(
                alignment: .leading,
                spacing: 4
            ) {

                Text(tool.title)
                    .font(.headline)

                Text(tool.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if tool.isAvailable {

                Text(tool.timeEstimate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {

                Text("Coming Soon")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Color.orange.opacity(0.15)
                    )
                    .clipShape(
                        Capsule()
                    )
            }
        }
        .padding(.vertical, 4)
    }
}
