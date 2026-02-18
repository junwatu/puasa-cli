// Swift equivalent of ramadan-config.ts — persistent config storage using UserDefaults / JSON file

import Foundation

// MARK: - Config store model

public struct StoredLocation: Codable, Sendable {
    public var city: String?
    public var country: String?
    public var latitude: Double?
    public var longitude: Double?
}

public struct StoredPrayerSettings: Sendable {
    public let method: Int
    public let school: Int
    public let timezone: String?
}

private struct ConfigStore: Codable {
    var city: String?
    var country: String?
    var latitude: Double?
    var longitude: Double?
    var method: Int?
    var school: Int?
    var timezone: String?
    var firstRozaDate: String?
    var format24h: Bool?
}

// MARK: - Constants

private let defaultMethod = 2
private let defaultSchool = 0

// MARK: - Config file location

private func configFileURL() -> URL {
    if let envPath = ProcessInfo.processInfo.environment["RAMADAN_CLI_CONFIG_DIR"] {
        return URL(fileURLWithPath: envPath).appendingPathComponent("ramadan-config.json")
    }
    let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    let dir = appSupport.appendingPathComponent("ramadan-cli")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent("config.json")
}

// MARK: - Read / write helpers

private func loadStore() -> ConfigStore {
    let url = configFileURL()
    guard let data = try? Data(contentsOf: url),
          let store = try? JSONDecoder().decode(ConfigStore.self, from: data) else {
        return ConfigStore(method: defaultMethod, school: defaultSchool, format24h: false)
    }
    return store
}

private func saveStore(_ store: ConfigStore) {
    let url = configFileURL()
    if let data = try? JSONEncoder().encode(store) {
        try? data.write(to: url, options: .atomic)
    }
}

// MARK: - Public API (mirrors ramadan-config.ts exports)

public func getStoredLocation() -> StoredLocation {
    let store = loadStore()
    return StoredLocation(
        city: store.city,
        country: store.country,
        latitude: store.latitude,
        longitude: store.longitude
    )
}

public func hasStoredLocation() -> Bool {
    let loc = getStoredLocation()
    let hasCityCountry = loc.city != nil && loc.country != nil
    let hasCoords = loc.latitude != nil && loc.longitude != nil
    return hasCityCountry || hasCoords
}

public func getStoredPrayerSettings() -> StoredPrayerSettings {
    let store = loadStore()
    return StoredPrayerSettings(
        method: store.method ?? defaultMethod,
        school: store.school ?? defaultSchool,
        timezone: store.timezone
    )
}

public func setStoredLocation(_ location: StoredLocation) {
    var store = loadStore()
    if let city = location.city { store.city = city }
    if let country = location.country { store.country = country }
    if let lat = location.latitude { store.latitude = lat }
    if let lon = location.longitude { store.longitude = lon }
    saveStore(store)
}

public func setStoredTimezone(_ timezone: String?) {
    guard let tz = timezone, !tz.isEmpty else { return }
    var store = loadStore()
    store.timezone = tz
    saveStore(store)
}

public func setStoredMethod(_ method: Int) {
    var store = loadStore()
    store.method = method
    saveStore(store)
}

public func setStoredSchool(_ school: Int) {
    var store = loadStore()
    store.school = school
    saveStore(store)
}

public func getStoredFirstRozaDate() -> String? {
    return loadStore().firstRozaDate
}

private let isoDateRegex = try! NSRegularExpression(pattern: #"^\d{4}-\d{2}-\d{2}$"#)

public func setStoredFirstRozaDate(_ date: String) throws {
    let range = NSRange(date.startIndex..., in: date)
    guard isoDateRegex.firstMatch(in: date, range: range) != nil else {
        throw ConfigError.invalidDate("Invalid first roza date. Use YYYY-MM-DD.")
    }
    var store = loadStore()
    store.firstRozaDate = date
    saveStore(store)
}

public func clearStoredFirstRozaDate() {
    var store = loadStore()
    store.firstRozaDate = nil
    saveStore(store)
}

public func clearRamadanConfig() {
    let url = configFileURL()
    try? FileManager.default.removeItem(at: url)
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
    let current = loadStore().method ?? defaultMethod
    if shouldApplyRecommendedMethod(current: current, recommended: recommended) {
        setStoredMethod(recommended)
    }
}

private func maybeSetRecommendedSchool(country: String) {
    let recommended = getRecommendedSchool(country: country)
    let current = loadStore().school ?? defaultSchool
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
