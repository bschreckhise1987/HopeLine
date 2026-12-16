//
//  MainTabView.swift
//  HopeLine
//

//  Created by StalkyTwig1987 on 12/16/26.
//

import SwiftUI
import Combine

// MARK: - App Tab

// The five tabs in the app's bottom bar, matching the prototype.
enum AppTab {

    case home
    case tools
    case progress
    case meetings
    case help
}

// MARK: - Tab Router

// Holds the selected tab so any screen can jump straight to
// urgent support — or any other tab — without threading bindings
// through every view.
final class TabRouter: ObservableObject {

    // The shared router (singleton pattern).
    static let shared = TabRouter()

    // The tab currently on screen.
    @Published var selection: AppTab = .home

    // Private so only the shared instance exists.
    private init() {}
}

// MARK: - Main Tab View

// The signed-in app shell: five tabs matching the prototype —
// Home, Tools, Progress, Meetings, and Help. Each tab owns its
// own NavigationStack, so navigation state is preserved when the
// user switches tabs and comes back. The Help tab keeps urgent
// support reachable from every screen in the app.
struct MainTabView: View {

    // The selected tab, shared so any screen can jump to Help.
    @ObservedObject private var router = TabRouter.shared

    // MARK: - Body

    var body: some View {

        TabView(selection: $router.selection) {

            // MARK: Home

            NavigationStack {

                HomeView()
            }
            .tabItem {

                Label(
                    "Home",
                    systemImage: "house.fill"
                )
            }
            .tag(AppTab.home)

            // MARK: Tools

            NavigationStack {

                CopingToolsView()
            }
            .tabItem {

                Label(
                    "Tools",
                    systemImage: "leaf.fill"
                )
            }
            .tag(AppTab.tools)

            // MARK: Progress

            NavigationStack {

                ProgressDashboardView()
            }
            .tabItem {

                Label(
                    "Progress",
                    systemImage: "chart.line.uptrend.xyaxis"
                )
            }
            .tag(AppTab.progress)

            // MARK: Meetings

            NavigationStack {

                MeetingsView()
            }
            .tabItem {

                Label(
                    "Meetings",
                    systemImage: "person.3.fill"
                )
            }
            .tag(AppTab.meetings)

            // MARK: Help

            NavigationStack {

                CrisisView()
            }
            .tabItem {

                Label(
                    "Help",
                    systemImage: "lifepreserver.fill"
                )
            }
            .tag(AppTab.help)
        }
    }
}

// MARK: - Get Help Toolbar Item

// The Get help toolbar button shown on each tab's root screen.
// One tap jumps straight to the Help tab, so urgent support is
// available from every screen in the app.
struct GetHelpToolbarItem: View {

    var body: some View {

        Button {

            TabRouter.shared.selection = .help
        } label: {

            Label(
                "Get help",
                systemImage: "lifepreserver.fill"
            )
        }
        .foregroundStyle(.red)
    }
}
