// RamadanConfig — public types and backward-compatible free functions
// The free functions delegate to a module-level FileConfigStorage so the CLI
// continues to work without changes.

import Foundation

// MARK: - Public types

public struct StoredLocation: Codable, Sendable {
    public var city: String?
    public var country: String?
    public var latitude: Double?
    public var longitude: Double?

    public init(city: String? = nil, country: String? = nil, latitude: Double? = nil, longitude: Double? = nil) {
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
    }
}

public struct StoredPrayerSettings: Codable, Sendable {
    public let method: Int
    public let school: Int
    public let timezone: String?

    public init(method: Int, school: Int, timezone: String?) {
        self.method = method
        self.school = school
        self.timezone = timezone
    }
}

// MARK: - Shared utilities

let isoDateRegex = try! NSRegularExpression(pattern: #"^\d{4}-\d{2}-\d{2}$"#)

// MARK: - Default file storage (used by free functions below)

private let _fileStorage = FileConfigStorage()

// MARK: - Free functions (backward-compatible API for CLI)

public func getStoredLocation() -> StoredLocation {
    _fileStorage.loadLocation()
}

public func hasStoredLocation() -> Bool {
    let loc = _fileStorage.loadLocation()
    let hasCityCountry = loc.city != nil && loc.country != nil
    let hasCoords = loc.latitude != nil && loc.longitude != nil
    return hasCityCountry || hasCoords
}

public func getStoredPrayerSettings() -> StoredPrayerSettings {
    StoredPrayerSettings(
        method: _fileStorage.loadMethod(),
        school: _fileStorage.loadSchool(),
        timezone: _fileStorage.loadTimezone()
    )
}

public func setStoredLocation(_ location: StoredLocation) {
    _fileStorage.saveLocation(location)
}

public func setStoredTimezone(_ timezone: String?) {
    _fileStorage.saveTimezone(timezone)
}

public func setStoredMethod(_ method: Int) {
    _fileStorage.saveMethod(method)
}

public func setStoredSchool(_ school: Int) {
    _fileStorage.saveSchool(school)
}

public func getStoredFirstRozaDate() -> String? {
    _fileStorage.loadFirstRozaDate()
}

public func setStoredFirstRozaDate(_ date: String) throws {
    let range = NSRange(date.startIndex..., in: date)
    guard isoDateRegex.firstMatch(in: date, range: range) != nil else {
        throw ConfigError.invalidDate("Invalid first roza date. Use YYYY-MM-DD.")
    }
    _fileStorage.saveFirstRozaDate(date)
}

public func clearStoredFirstRozaDate() {
    _fileStorage.saveFirstRozaDate(nil)
}

public func clearRamadanConfig() {
    _fileStorage.clearAll()
}

public func saveAutoDetectedSetup(_ location: GeoLocation) {
    setStoredLocation(StoredLocation(
        city: location.city,
        country: location.country,
        latitude: location.latitude,
        longitude: location.longitude
    ))
    setStoredTimezone(location.timezone)
    maybeSetRecommendedMethod(country: location.country)
    maybeSetRecommendedSchool(country: location.country)
}

public func shouldApplyRecommendedMethod(current: Int, recommended: Int) -> Bool {
    current == defaultMethod || current == recommended
}

public func shouldApplyRecommendedSchool(current: Int, recommended: Int) -> Bool {
    current == defaultSchool || current == recommended
}

private func maybeSetRecommendedMethod(country: String) {
    guard let recommended = getRecommendedMethod(country: country) else { return }
    let current = _fileStorage.loadMethod()
    if shouldApplyRecommendedMethod(current: current, recommended: recommended) {
        setStoredMethod(recommended)
    }
}

private func maybeSetRecommendedSchool(country: String) {
    let recommended = getRecommendedSchool(country: country)
    let current = _fileStorage.loadSchool()
    if shouldApplyRecommendedSchool(current: current, recommended: recommended) {
        setStoredSchool(recommended)
    }
}

// MARK: - Errors

public enum ConfigError: Error, LocalizedError {
    case invalidDate(String)

    public var errorDescription: String? {
        switch self {
        case .invalidDate(let msg): return msg
        }
    }
}
