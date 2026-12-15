//
//  GeocodingService.swift
//  HopeLine
//

//  Created by StalkyTwig1987 on 12/15/26.
//

import Foundation
import CoreLocation

// MARK: - Geocoded Place

// One place matched from a city, town, or postal code search:
// a friendly name like "Canton, OH" and the coordinate the
// nearby-meetings search centers on.
struct GeocodedPlace {

    // The friendly name, like "Canton, OH".
    let name: String

    // Where to search for meetings.
    let coordinate: CLLocationCoordinate2D
}

// MARK: - Geocoding Error

// The two ways a place lookup can fail, each with a plain-language
// message for the Meetings screen.
enum GeocodingError: LocalizedError {

    // Nothing matched the search text.
    case noResults

    // The lookup itself failed — usually no connection.
    case lookupFailed

    var errorDescription: String? {

        switch self {

        case .noResults:
            return
                "We couldn't find that place. Try a city name like \"Canton\" or a postal code like \"44720\"."

        case .lookupFailed:
            return
                "Location search isn't available right now. Check your connection and try again."
        }
    }
}

// MARK: - Geocoding Service

// Turns a city, town, or postal code into a coordinate using
// Apple's built-in geocoder (CoreLocation) — no API key, no
// secrets, same as Maps.
final class GeocodingService {

    // The shared service instance (singleton pattern).
    static let shared = GeocodingService()

    // Private so only the shared instance exists.
    private init() {}

    // MARK: - Geocode

    // Looks up the search text and returns the best-matching
    // place. Runs on the main actor because the geocoder
    // requires it.
    @MainActor
    func geocode(
        _ query: String
    ) async throws -> GeocodedPlace {

        let cleanedQuery = query.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedQuery.isEmpty else {
            throw GeocodingError.noResults
        }

        let placemarks: [CLPlacemark]

        do {
            placemarks = try await CLGeocoder()
                .geocodeAddressString(
                    cleanedQuery
                )
        }

        catch {
            throw GeocodingError.lookupFailed
        }

        guard
            let placemark = placemarks.first,
            let coordinate = placemark.location?.coordinate
        else {
            throw GeocodingError.noResults
        }

        return GeocodedPlace(
            name: displayName(
                for: placemark
            ),
            coordinate: coordinate
        )
    }

    // MARK: - Display Name

    // Builds a short, friendly name from the placemark, like
    // "Canton, OH". Falls back through locality, then the
    // placemark's own name, so something reasonable always
    // shows.
    private func displayName(
        for placemark: CLPlacemark
    ) -> String {

        var parts: [String] = []

        if
            let locality = placemark.locality,
            !locality.isEmpty {

            parts.append(locality)
        }

        if
            let region = placemark.administrativeArea,
            !region.isEmpty {

            parts.append(region)
        }

        if
            parts.isEmpty,
            let fallback = placemark.name,
            !fallback.isEmpty {

            parts.append(fallback)
        }

        return
            parts.isEmpty
            ? "your search"
            : parts.joined(separator: ", ")
    }
}
