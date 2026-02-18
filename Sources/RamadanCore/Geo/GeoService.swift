// Swift equivalent of geo.ts — geolocation detection with multiple provider fallback

import Foundation

// MARK: - IP-based geolocation providers

private struct IpApiResponse: Decodable {
    let city: String
    let country: String
    let lat: Double
    let lon: Double
    let timezone: String?
}

private struct IpapiCoResponse: Decodable {
    let city: String
    let country_name: String
    let latitude: Double
    let longitude: Double
    let timezone: String?
}

private struct IpWhoisResponse: Decodable {
    let success: Bool
    let city: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timezone: TimezoneObject?

    struct TimezoneObject: Decodable {
        let id: String?
    }
}

private struct OpenMeteoResult: Decodable {
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timezone: String?
}

private struct OpenMeteoResponse: Decodable {
    let results: [OpenMeteoResult]?
}

private func fetchJSON<T: Decodable>(url: URL) async throws -> T {
    let (data, _) = try await URLSession.shared.data(from: url)
    return try JSONDecoder().decode(T.self, from: data)
}

private func tryIpApi() async -> GeoLocation? {
    guard let url = URL(string: "http://ip-api.com/json/?fields=city,country,lat,lon,timezone") else { return nil }
    guard let resp: IpApiResponse = try? await fetchJSON(url: url) else { return nil }
    return GeoLocation(
        city: resp.city,
        country: resp.country,
        latitude: resp.lat,
        longitude: resp.lon,
        timezone: resp.timezone ?? ""
    )
}

private func tryIpapiCo() async -> GeoLocation? {
    guard let url = URL(string: "https://ipapi.co/json/") else { return nil }
    guard let resp: IpapiCoResponse = try? await fetchJSON(url: url) else { return nil }
    return GeoLocation(
        city: resp.city,
        country: resp.country_name,
        latitude: resp.latitude,
        longitude: resp.longitude,
        timezone: resp.timezone ?? ""
    )
}

private func tryIpWhois() async -> GeoLocation? {
    guard let url = URL(string: "https://ipwho.is/") else { return nil }
    guard let resp: IpWhoisResponse = try? await fetchJSON(url: url) else { return nil }
    guard resp.success else { return nil }
    return GeoLocation(
        city: resp.city,
        country: resp.country,
        latitude: resp.latitude,
        longitude: resp.longitude,
        timezone: resp.timezone?.id ?? ""
    )
}

/// Tries 3 IP geolocation providers sequentially. Returns the first successful result.
public func guessLocation() async -> GeoLocation? {
    if let loc = await tryIpApi() { return loc }
    if let loc = await tryIpapiCo() { return loc }
    return await tryIpWhois()
}

/// Geocodes a city name/query to coordinates using Open-Meteo geocoding API.
public func guessCityCountry(query: String) async -> CityCountryGuess? {
    let trimmed = query.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty else { return nil }

    var comps = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
    comps.queryItems = [
        URLQueryItem(name: "name", value: trimmed),
        URLQueryItem(name: "count", value: "1"),
        URLQueryItem(name: "language", value: "en"),
        URLQueryItem(name: "format", value: "json"),
    ]

    guard let url = comps.url else { return nil }
    guard let resp: OpenMeteoResponse = try? await fetchJSON(url: url) else { return nil }
    guard let first = resp.results?.first else { return nil }

    return CityCountryGuess(
        city: first.name,
        country: first.country,
        latitude: first.latitude,
        longitude: first.longitude,
        timezone: first.timezone
    )
}
