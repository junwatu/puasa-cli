// UserDefaultsConfigStorage — UserDefaults-backed config (used by SwiftUI apps)
// Keys use "ramadan." prefix, compatible with @AppStorage("ramadan.city") etc.

import Foundation

public final class UserDefaultsConfigStorage: ConfigStorage, @unchecked Sendable {
    private let defaults: UserDefaults
    private let prefix: String

    public init(defaults: UserDefaults = .standard, prefix: String = "ramadan.") {
        self.defaults = defaults
        self.prefix = prefix
    }

    private func key(_ name: String) -> String { "\(prefix)\(name)" }

    // MARK: - Location

    public func loadLocation() -> StoredLocation {
        StoredLocation(
            city: defaults.string(forKey: key("city")),
            country: defaults.string(forKey: key("country")),
            latitude: defaults.object(forKey: key("latitude")) as? Double,
            longitude: defaults.object(forKey: key("longitude")) as? Double
        )
    }

    public func saveLocation(_ location: StoredLocation) {
        defaults.set(location.city, forKey: key("city"))
        defaults.set(location.country, forKey: key("country"))
        if let lat = location.latitude { defaults.set(lat, forKey: key("latitude")) }
        if let lon = location.longitude { defaults.set(lon, forKey: key("longitude")) }
    }

    // MARK: - Method / School

    public func loadMethod() -> Int {
        defaults.object(forKey: key("method")) as? Int ?? defaultMethod
    }
    public func saveMethod(_ method: Int) { defaults.set(method, forKey: key("method")) }

    public func loadSchool() -> Int {
        defaults.object(forKey: key("school")) as? Int ?? defaultSchool
    }
    public func saveSchool(_ school: Int) { defaults.set(school, forKey: key("school")) }

    // MARK: - Timezone

    public func loadTimezone() -> String? { defaults.string(forKey: key("timezone")) }
    public func saveTimezone(_ timezone: String?) { defaults.set(timezone, forKey: key("timezone")) }

    // MARK: - First Roza Date

    public func loadFirstRozaDate() -> String? { defaults.string(forKey: key("firstRozaDate")) }
    public func saveFirstRozaDate(_ date: String?) { defaults.set(date, forKey: key("firstRozaDate")) }

    // MARK: - Clear

    public func clearAll() {
        let keys = ["city", "country", "latitude", "longitude", "method", "school", "timezone", "firstRozaDate"]
        for k in keys { defaults.removeObject(forKey: key(k)) }
    }
}
