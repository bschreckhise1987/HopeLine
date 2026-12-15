//
//  MeetingsView.swift
//  HopeLine
//
//  Created by StalkyTwig1987 on 11/4/26.
//

import SwiftUI
import MapKit
import CoreLocation

// The Recovery Meetings screen. Uses the phone's location to load real
// NA meetings from Supabase (already sorted by distance), pins them on
// a map, and lists them with search and type filters.
struct MeetingsView: View {

    // Owns the user's location and permission state.
    @StateObject private var locationService = LocationService()
    @State private var searchText = ""
    @State private var selectedFilter: MeetingFilter = .all

    @State private var mapPosition: MapCameraPosition = .userLocation(followsHeading: false, fallback: .automatic)

    // MARK: - Live Meeting State

    // The real meetings loaded from the nearby_meetings database
    // function, closest first.
    @State private var nearbyMeetings: [NearbyMeeting] = []

    // The meeting guide IDs the signed-in user has favorited,
    // so the list can show hearts and honor the Favorites filter.
    @State private var favoriteGuideIds: Set<String> = []
    @State private var isLoadingMeetings = false
    @State private var meetingsErrorMessage: String?

    // MARK: - Location Search State

    // The text typed into the city / postal code search field.
    @State private var locationSearchText = ""

    // True while a city or postal code is being looked up.
    @State private var isSearchingLocation = false

    // An inline message under the search field when a place
    // can't be found or the lookup fails.
    @State private var locationSearchMessage: String?

    // The friendly name of the place the meetings are centered
    // on, like "Canton, OH". nil means device location.
    @State private var searchedPlaceName: String?

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // MARK: - Header

                VStack(alignment: .leading, spacing: 8) {

                    Text("👥 Recovery Meetings")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text(
                        "Find support, connection, and a place to keep showing up."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                // MARK: - Search

                HStack(spacing: 12) {

                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField(
                        "Search meetings or locations",
                        text: $searchText
                    )

                    if !searchText.isEmpty {

                        Button {
                            searchText = ""
                        } label: {

                            Image(
                                systemName: "xmark.circle.fill"
                            )
                            .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
                .background(
                    Color(.secondarySystemBackground)
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

                // MARK: - Filters

                Picker(
                    "Meeting Type",
                    selection: $selectedFilter
                ) {
                    ForEach(MeetingFilter.allCases) { filter in

                        Text(filter.title)
                            .tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                // MARK: - Encouragement

                VStack(alignment: .leading, spacing: 10) {

                    Label(
                        "You Don't Have to Do This Alone",
                        systemImage: "heart.fill"
                    )
                    .font(.headline)

                    Text(
                        "Connection is an important part of recovery. Find a meeting that works for you and take the next step."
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

                // MARK: - Location Search

                // For when the user can't or doesn't want to use
                // device location: type a city, town, or postal
                // code and search there instead.
                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "Search by City, Town, or Postal Code",
                        systemImage: "location.magnifyingglass"
                    )
                    .font(.headline)

                    HStack(spacing: 12) {

                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)

                        TextField(
                            "City, town or postal code",
                            text: $locationSearchText
                        )
                        .onSubmit {

                            Task {
                                await searchByPlace()
                            }
                        }

                        if isSearchingLocation {

                            ProgressView()
                        }
                    }
                    .padding()
                    .background(
                        Color(.secondarySystemBackground)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )

                    HStack(spacing: 12) {

                        Button {

                            Task {
                                await searchByPlace()
                            }
                        } label: {

                            Label(
                                "Search",
                                systemImage: "magnifyingglass"
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(
                            !hasLocationSearchText
                                || isSearchingLocation
                        )

                        Button {

                            locationSearchText = ""
                            locationSearchMessage = nil

                            locationService.requestLocation()
                        } label: {

                            Label(
                                "Use My Location",
                                systemImage: "location.fill"
                            )
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isSearchingLocation)
                    }

                    if let locationSearchMessage {

                        Text(locationSearchMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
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

                // MARK: - Map

                VStack(alignment: .leading, spacing: 12) {

                    HStack {

                        Text(
                            searchedPlaceName == nil
                                ? "Find Meetings Near You"
                                : "Meetings near \(searchedPlaceName ?? "")"
                        )
                        .font(.title3)
                        .fontWeight(.semibold)

                        Spacer()

                        Image(systemName: "location.fill")
                            .foregroundStyle(.blue)
                    }

                    Map(position: $mapPosition) {

                        UserAnnotation()

                        ForEach(displayedMeetings) { meeting in

                            if let coordinate = meeting.coordinate {

                                Marker(
                                    meeting.name,
                                    systemImage:
                                        meeting.isOnline
                                        ? "video.fill"
                                        : "person.3.fill",
                                    coordinate: coordinate
                                )
                            }
                        }
                    }
                    .frame(height: 230)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 16)
                    )

                    Text(
                        "Meetings within your search area, closest first."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                // MARK: - Meeting List

                VStack(alignment: .leading, spacing: 16) {

                    Text("Meetings Near You")
                        .font(.title2)
                        .fontWeight(.semibold)

                    if isLoadingMeetings {

                        HStack(spacing: 12) {

                            ProgressView()

                            Text(
                                "Finding meetings near you..."
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                        .padding()
                    }

                    else if let meetingsErrorMessage {

                        VStack(alignment: .leading, spacing: 12) {

                            Label(
                                "Couldn't Load Meetings",
                                systemImage:
                                    "exclamationmark.triangle.fill"
                            )
                            .font(.headline)
                            .foregroundStyle(.orange)

                            Text(meetingsErrorMessage)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Button(
                                "Try Again"
                            ) {
                                locationService.requestLocation()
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
                    }

                    else if nearbyMeetings.isEmpty {

                        VStack(alignment: .leading, spacing: 12) {

                            Label(
                                searchedPlaceName == nil
                                    ? "Waiting for Your Location"
                                    : "No Meetings Found There",
                                systemImage:
                                    searchedPlaceName == nil
                                    ? "location.circle.fill"
                                    : "magnifyingglass"
                            )
                            .font(.headline)

                            Text(
                                searchedPlaceName == nil
                                    ? (locationService.errorMessage
                                        ?? "HopeLine uses your location to find recovery meetings near you — wherever you are. You can also search by city or postal code above.")
                                    : "No recovery meetings were found within 100 miles of \(searchedPlaceName ?? ""). Try a nearby city or postal code."
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                            Button(
                                "Find Meetings Near Me"
                            ) {
                                locationService.requestLocation()
                            }
                            .buttonStyle(.borderedProminent)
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

                    else {

                        Text(
                            "\(filteredMeetings.count) meetings found"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        ForEach(filteredMeetings) { meeting in

                            NavigationLink {

                                MeetingDetailView(
                                    meeting: meeting
                                )

                            } label: {

                                MeetingCard(
                                    meeting: meeting,
                                    isFavorite:
                                        favoriteGuideIds
                                            .contains(
                                                meeting
                                                    .meetingGuideID ?? ""
                                            )
                                ) { selected in

                                    openDirections(
                                        to: selected
                                    )
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // MARK: - Can't Find a Meeting

                VStack(alignment: .leading, spacing: 12) {

                    Label(
                        "Can't find what you need?",
                        systemImage:
                            "questionmark.circle.fill"
                    )
                    .font(.headline)

                    Text(
                        "HopeLine lists Narcotics Anonymous meetings across the United States. More meeting sources and recovery resources will be added as HopeLine grows."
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
        .navigationTitle("Meetings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {

            ToolbarItem(
                placement: .topBarTrailing
            ) {

                NavigationLink {

                    CrisisView()

                } label: {

                    Image(
                        systemName:
                            "lifepreserver.fill"
                    )
                    .foregroundStyle(.red)
                }
            }
        }

        .task {
            locationService.requestLocation()
            await loadFavorites()
        }
        // Whenever a location arrives, center the map on it and load
        // the meetings around it.
        .onChange(of: locationService.currentLocation) { _, location in

            guard let location else {
                return
            }

            // Device location takes over from any place search.
            searchedPlaceName = nil

            mapPosition = .region(
                MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(
                        latitudeDelta: 0.10,
                        longitudeDelta: 0.10
                    )
                )
            )

            Task {
                await loadMeetings(near: location)
            }
        }
    }

    // MARK: - Load Meetings

    // Calls the nearby_meetings database function with widening search
    // radii (10, 25, 50, then 100 miles) so rural users still get
    // results.
    private func loadMeetings(near location: CLLocation) async {

        isLoadingMeetings = true
        meetingsErrorMessage = nil

        do {

            nearbyMeetings =
                try await NearbyMeetingService.shared
                .fetchNearbyMeetingsWithWidening(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude
                )
        }

        catch {

            meetingsErrorMessage =
                "HopeLine couldn't load meetings right now. Check your internet connection and try again."
        }

        isLoadingMeetings = false
    }

    // MARK: - Search by Place

    // True when the location search field has something to
    // search.
    private var hasLocationSearchText: Bool {

        !locationSearchText
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            .isEmpty
    }

    // Geocodes the city, town, or postal code the user typed and
    // loads the meetings around it — the same distance-sorted
    // widening search device location uses.
    private func searchByPlace() async {

        guard
            hasLocationSearchText,
            !isSearchingLocation
        else {
            return
        }

        isSearchingLocation = true
        locationSearchMessage = nil

        do {

            let place = try await GeocodingService.shared
                .geocode(locationSearchText)

            searchedPlaceName = place.name

            mapPosition = .region(
                MKCoordinateRegion(
                    center: place.coordinate,
                    span: MKCoordinateSpan(
                        latitudeDelta: 0.10,
                        longitudeDelta: 0.10
                    )
                )
            )

            await loadMeetings(
                near: CLLocation(
                    latitude: place.coordinate.latitude,
                    longitude: place.coordinate.longitude
                )
            )
        }

        catch {

            locationSearchMessage =
                error.localizedDescription
        }

        isSearchingLocation = false
    }

    // MARK: - Directions

    // Opens Apple Maps with the meeting as the destination. Only
    // in-person meetings have coordinates to route to.
    private func openDirections(to meeting: NearbyMeeting) {

        guard let coordinate = meeting.coordinate
        else {
            return
        }

        let urlString =
            "https://maps.apple.com/?daddr=\(coordinate.latitude),\(coordinate.longitude)&q=\(meeting.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"

        guard let url = URL(string: urlString)
        else {
            return
        }

        openURL(url)
    }

    // MARK: - Load Favorites

    // Best effort: if the read fails the hearts and the
    // Favorites filter simply start empty.
    private func loadFavorites() async {

        guard
            let favorites =
                try? await MeetingFavoriteService
                    .shared
                    .fetchFavoriteGuideIds()
        else {
            return
        }

        favoriteGuideIds = favorites
    }

    // MARK: - Displayed Meetings

    // Everything within the map area — used for map pins

    private var displayedMeetings: [NearbyMeeting] {
        nearbyMeetings
    }

    // MARK: - Filtered Meetings

    // The nearby meetings after the type filter (All/In Person/Online)
    // and search text are applied — this is what the list shows.
    private var filteredMeetings: [NearbyMeeting] {

        let meetings =
            nearbyMeetings.filter { meeting in

            let matchesType: Bool

            switch selectedFilter {

            case .all:
                matchesType = true

            case .inPerson:
                matchesType =
                    meeting.isOnline == false

            case .online:
                matchesType =
                    meeting.isOnline

            case .favorites:
                matchesType =
                    favoriteGuideIds
                        .contains(
                            meeting
                                .meetingGuideID ?? ""
                        )
            }

            let trimmedSearch =
                searchText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )

            let matchesSearch =
                trimmedSearch.isEmpty ||
                meeting.name.localizedCaseInsensitiveContains(
                    trimmedSearch
                ) ||
                (meeting.city ?? "")
                    .localizedCaseInsensitiveContains(trimmedSearch) ||
                (meeting.address ?? "")
                    .localizedCaseInsensitiveContains(trimmedSearch)

            return matchesType && matchesSearch
        }

        // The database sorts by distance, but hundreds of
        // meetings can share the same distance (same venue,
        // or online meetings geocoded to the city center).
        // Day and time break those ties so the list reads in
        // schedule order instead of a random jumble.
        return meetings.sorted {
            first, second in

            if
                first.distanceMiles !=
                    second.distanceMiles {

                return
                    (first.distanceMiles ?? 0)
                        < (second.distanceMiles ?? 0)
            }

            if
                first.weekdayIndex !=
                    second.weekdayIndex {

                return
                    first.weekdayIndex
                        < second.weekdayIndex
            }

            return
                (first.meetingTime ?? "")
                    < (second.meetingTime ?? "")
        }
    }
}

// MARK: - Meeting Card

// One meeting in the list: name, type badge, distance, day and time,
// location, and a Join (online) or Directions (in person) button.
private struct MeetingCard: View {

    let meeting: NearbyMeeting

    // Whether this meeting is in the user's favorites.
    let isFavorite: Bool

    let onDirections: (NearbyMeeting) -> Void

    private var meetingType: MeetingType {

        meeting.isOnline ? .online : .inPerson
    }

    var body: some View {

        VStack(
            alignment: .leading,
            spacing: 14
        ) {

            // MARK: Header

            HStack(alignment: .top) {

                VStack(
                    alignment: .leading,
                    spacing: 6
                ) {

                    Text(meeting.name)
                        .font(.headline)

                    MeetingTypeBadge(
                        type: meetingType
                    )
                }

                Spacer()

                if isFavorite {

                    Image(
                        systemName:
                            "heart.fill"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.red)
                }

                if let distance =
                    meeting.formattedDistance {

                    Text(distance)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.blue)
                }
            }

            Divider()

            // MARK: Date and Time

            Label(
                "\(meeting.meetingDay ?? "Call for details") at \(meeting.formattedTime ?? "Call for details")",
                systemImage: "calendar"
            )
            .font(.subheadline)

            // MARK: Location

            Label(
                meeting.isOnline
                    ? "Online Meeting"
                    : meeting.locationDescription,
                systemImage:
                    meeting.isOnline
                    ? "video.fill"
                    : "mappin.and.ellipse"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            // MARK: Actions

            HStack {

                if meeting.isOnline {

                    if
                        let urlString =
                            meeting.onlineURL,
                        let url = URL(string: urlString) {

                        Link(
                            destination: url
                        ) {

                            Label(
                                "Join",
                                systemImage: "video.fill"
                            )
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                else {

                    Button {

                        onDirections(meeting)

                    } label: {

                        Label(
                            "Directions",
                            systemImage:
                                "arrow.triangle.turn.up.right.diamond.fill"
                        )
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding()
        .background(
            Color(.secondarySystemBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 16)
        )
    }
}

// MARK: - Meeting Type Badge

// The small colored capsule showing "In Person" or "Online".
struct MeetingTypeBadge: View {

    let type: MeetingType

    var body: some View {

        Label(
            type.title,
            systemImage: type.icon
        )
        .font(.caption)
        .fontWeight(.semibold)
        .foregroundStyle(type.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            type.color.opacity(0.12)
        )
        .clipShape(
            Capsule()
        )
    }
}

// MARK: - Meeting Type

// Display info (title, icon, color) for the two kinds of meetings.
enum MeetingType {

    case inPerson
    case online

    var title: String {

        switch self {

        case .inPerson:
            return "In Person"

        case .online:
            return "Online"
        }
    }

    var icon: String {

        switch self {

        case .inPerson:
            return "person.3.fill"

        case .online:
            return "video.fill"
        }
    }

    var color: Color {

        switch self {

        case .inPerson:
            return .blue

        case .online:
            return .green
        }
    }
}

// MARK: - Meeting Filter

// The segmented control's options: All, In Person, Online.
private enum MeetingFilter:
    String,
    CaseIterable,
    Identifiable {

    case all
    case inPerson
    case online
    case favorites

    var id: String {
        rawValue
    }

    var title: String {

        switch self {

        case .all:
            return "All"

        case .inPerson:
            return "In Person"

        case .online:
            return "Online"

        case .favorites:
            return "Favorites"
        }
    }
}

// MARK: - Nearby Meeting Display Helpers

// Joins address, city, and state into one readable line, or a
// fallback when the meeting has no address on file.
private extension NearbyMeeting {

    // The meeting's day as a sortable index
    // (Sunday = 0), used to order meetings that
    // share the same distance.
    var weekdayIndex: Int {

        switch meetingDay {

        case "Sunday":
            return 0

        case "Monday":
            return 1

        case "Tuesday":
            return 2

        case "Wednesday":
            return 3

        case "Thursday":
            return 4

        case "Friday":
            return 5

        case "Saturday":
            return 6

        default:
            return 7
        }
    }

    var locationDescription: String {

        let parts =
            [
                address,
                city,
                state
            ]
            .compactMap { $0 }
            .filter { !$0.isEmpty }

        return
            parts.isEmpty
            ? "Call for details"
            : parts.joined(separator: ", ")
    }
}

// MARK: - Preview

#Preview {

    NavigationStack {
        MeetingsView()
    }
}
