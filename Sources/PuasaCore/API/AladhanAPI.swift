// Swift equivalent of api.ts — Aladhan prayer times API client

import Foundation

public enum AladhanError: Error, LocalizedError {
    case invalidResponse(String)
    case apiError(Int, String)
    case apiMessage(String)
    case networkError(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidResponse(let msg): return "Invalid API response: \(msg)"
        case .apiError(let code, let status): return "API \(code): \(status)"
        case .apiMessage(let msg): return "API returned message: \(msg)"
        case .networkError(let err): return err.localizedDescription
        }
    }
}

private let apiBase = "https://api.aladhan.com/v1"

private func formatDate(_ date: Date) -> String {
    let cal = Calendar.current
    let day = String(format: "%02d", cal.component(.day, from: date))
    let month = String(format: "%02d", cal.component(.month, from: date))
    let year = cal.component(.year, from: date)
    return "\(day)-\(month)-\(year)"
}

// Private top-level types for envelope decoding (Swift cannot nest types in generic functions)
private struct _RawEnvelope: Decodable {
    let code: Int
    let status: String
    let data: JSONValue
}

private struct _TypedEnvelope<T: Decodable>: Decodable {
    let code: Int
    let status: String
    let data: T
}

private func fetchAndParse<T: Decodable>(_ url: URL) async throws -> T {
    let (data, _) = try await URLSession.shared.data(from: url)
    let decoder = JSONDecoder()

    let rawEnvelope = try decoder.decode(_RawEnvelope.self, from: data)

    if rawEnvelope.code != 200 {
        throw AladhanError.apiError(rawEnvelope.code, rawEnvelope.status)
    }

    if case .string(let msg) = rawEnvelope.data {
        throw AladhanError.apiMessage(msg)
    }

    let typed = try decoder.decode(_TypedEnvelope<T>.self, from: data)
    return typed.data
}

// MARK: - Fetch options

public struct FetchByCityOptions: Sendable {
    public let city: String
    public let country: String
    public let method: Int?
    public let school: Int?
    public let date: Date?

    public init(city: String, country: String, method: Int? = nil, school: Int? = nil, date: Date? = nil) {
        self.city = city
        self.country = country
        self.method = method
        self.school = school
        self.date = date
    }
}

public struct FetchByAddressOptions: Sendable {
    public let address: String
    public let method: Int?
    public let school: Int?
    public let date: Date?

    public init(address: String, method: Int? = nil, school: Int? = nil, date: Date? = nil) {
        self.address = address
        self.method = method
        self.school = school
        self.date = date
    }
}

public struct FetchByCoordsOptions: Sendable {
    public let latitude: Double
    public let longitude: Double
    public let method: Int?
    public let school: Int?
    public let timezone: String?
    public let date: Date?

    public init(latitude: Double, longitude: Double, method: Int? = nil, school: Int? = nil, timezone: String? = nil, date: Date? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.method = method
        self.school = school
        self.timezone = timezone
        self.date = date
    }
}

public struct FetchCalendarByCityOptions: Sendable {
    public let city: String
    public let country: String
    public let year: Int
    public let month: Int?
    public let method: Int?
    public let school: Int?

    public init(city: String, country: String, year: Int, month: Int? = nil, method: Int? = nil, school: Int? = nil) {
        self.city = city
        self.country = country
        self.year = year
        self.month = month
        self.method = method
        self.school = school
    }
}

public struct FetchHijriCalendarByCityOptions: Sendable {
    public let city: String
    public let country: String
    public let year: Int
    public let month: Int
    public let method: Int?
    public let school: Int?

    public init(city: String, country: String, year: Int, month: Int, method: Int? = nil, school: Int? = nil) {
        self.city = city
        self.country = country
        self.year = year
        self.month = month
        self.method = method
        self.school = school
    }
}

public struct FetchHijriCalendarByAddressOptions: Sendable {
    public let address: String
    public let year: Int
    public let month: Int
    public let method: Int?
    public let school: Int?

    public init(address: String, year: Int, month: Int, method: Int? = nil, school: Int? = nil) {
        self.address = address
        self.year = year
        self.month = month
        self.method = method
        self.school = school
    }
}

// MARK: - API functions

public func fetchTimingsByCity(_ opts: FetchByCityOptions) async throws -> PrayerData {
    let date = formatDate(opts.date ?? Date())
    var comps = URLComponents(string: "\(apiBase)/timingsByCity/\(date)")!
    var items: [URLQueryItem] = [
        URLQueryItem(name: "city", value: opts.city),
        URLQueryItem(name: "country", value: opts.country),
    ]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchTimingsByAddress(_ opts: FetchByAddressOptions) async throws -> PrayerData {
    let date = formatDate(opts.date ?? Date())
    var comps = URLComponents(string: "\(apiBase)/timingsByAddress/\(date)")!
    var items: [URLQueryItem] = [URLQueryItem(name: "address", value: opts.address)]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchTimingsByCoords(_ opts: FetchByCoordsOptions) async throws -> PrayerData {
    let date = formatDate(opts.date ?? Date())
    var comps = URLComponents(string: "\(apiBase)/timings/\(date)")!
    var items: [URLQueryItem] = [
        URLQueryItem(name: "latitude", value: "\(opts.latitude)"),
        URLQueryItem(name: "longitude", value: "\(opts.longitude)"),
    ]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    if let tz = opts.timezone { items.append(URLQueryItem(name: "timezonestring", value: tz)) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchCalendarByCity(_ opts: FetchCalendarByCityOptions) async throws -> [PrayerData] {
    let path: String
    if let month = opts.month {
        path = "\(opts.year)/\(month)"
    } else {
        path = "\(opts.year)"
    }
    var comps = URLComponents(string: "\(apiBase)/calendarByCity/\(path)")!
    var items: [URLQueryItem] = [
        URLQueryItem(name: "city", value: opts.city),
        URLQueryItem(name: "country", value: opts.country),
    ]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchHijriCalendarByAddress(_ opts: FetchHijriCalendarByAddressOptions) async throws -> [PrayerData] {
    var comps = URLComponents(string: "\(apiBase)/hijriCalendarByAddress/\(opts.year)/\(opts.month)")!
    var items: [URLQueryItem] = [URLQueryItem(name: "address", value: opts.address)]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchHijriCalendarByCity(_ opts: FetchHijriCalendarByCityOptions) async throws -> [PrayerData] {
    var comps = URLComponents(string: "\(apiBase)/hijriCalendarByCity/\(opts.year)/\(opts.month)")!
    var items: [URLQueryItem] = [
        URLQueryItem(name: "city", value: opts.city),
        URLQueryItem(name: "country", value: opts.country),
    ]
    if let m = opts.method { items.append(URLQueryItem(name: "method", value: "\(m)")) }
    if let s = opts.school { items.append(URLQueryItem(name: "school", value: "\(s)")) }
    comps.queryItems = items
    return try await fetchAndParse(comps.url!)
}

public func fetchMethods() async throws -> [String: CalculationMethod] {
    return try await fetchAndParse(URL(string: "\(apiBase)/methods")!)
}

public func fetchQibla(latitude: Double, longitude: Double) async throws -> QiblaData {
    return try await fetchAndParse(URL(string: "\(apiBase)/qibla/\(latitude)/\(longitude)")!)
}
