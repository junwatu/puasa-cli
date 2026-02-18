// RamadanConfigManager — @Observable config coordinator for SwiftUI apps

import Foundation

@available(macOS 14, iOS 17, *)
@Observable
public final class RamadanConfigManager {
    private let storage: ConfigStorage

    public var location: StoredLocation
    public var method: Int
    public var school: Int
    public var timezone: String?
    public var firstRozaDate: String?

    public init(storage: ConfigStorage) {
        self.storage = storage
        self.location = storage.loadLocation()
        self.method = storage.loadMethod()
        self.school = storage.loadSchool()
        self.timezone = storage.loadTimezone()
        self.firstRozaDate = storage.loadFirstRozaDate()
    }

    // MARK: - Mutators (update in-memory + persist)

    public func setLocation(_ loc: StoredLocation) {
        self.location = loc
        storage.saveLocation(loc)
    }

    public func setMethod(_ method: Int) {
        self.method = method
        storage.saveMethod(method)
    }

    public func setSchool(_ school: Int) {
        self.school = school
        storage.saveSchool(school)
    }

    public func setTimezone(_ tz: String?) {
        self.timezone = tz
        storage.saveTimezone(tz)
    }

    public func setFirstRozaDate(_ date: String?) throws {
        if let date, !date.isEmpty {
            let range = NSRange(date.startIndex..., in: date)
            guard isoDateRegex.firstMatch(in: date, range: range) != nil else {
                throw ConfigError.invalidDate("Invalid first roza date. Use YYYY-MM-DD.")
            }
        }
        self.firstRozaDate = date
        storage.saveFirstRozaDate(date)
    }

    public func clearFirstRozaDate() {
        self.firstRozaDate = nil
        storage.saveFirstRozaDate(nil)
    }

    // MARK: - Computed

    public var hasLocation: Bool {
        let hasCityCountry = location.city != nil && location.country != nil
        let hasCoords = location.latitude != nil && location.longitude != nil
        return hasCityCountry || hasCoords
    }

    public var prayerSettings: StoredPrayerSettings {
        StoredPrayerSettings(method: method, school: school, timezone: timezone)
    }

    // MARK: - Auto-detection

    public func saveAutoDetectedSetup(_ geo: GeoLocation) {
        setLocation(StoredLocation(
            city: geo.city,
            country: geo.country,
            latitude: geo.latitude,
            longitude: geo.longitude
        ))
        setTimezone(geo.timezone)
        maybeSetRecommendedMethod(country: geo.country)
        maybeSetRecommendedSchool(country: geo.country)
    }

    // MARK: - Clear

    public func clearAll() {
        storage.clearAll()
        self.location = StoredLocation()
        self.method = defaultMethod
        self.school = defaultSchool
        self.timezone = nil
        self.firstRozaDate = nil
    }

    // MARK: - Private

    private func maybeSetRecommendedMethod(country: String) {
        guard let recommended = getRecommendedMethod(country: country) else { return }
        if shouldApplyRecommendedMethod(current: method, recommended: recommended) {
            setMethod(recommended)
        }
    }

    private func maybeSetRecommendedSchool(country: String) {
        let recommended = getRecommendedSchool(country: country)
        if shouldApplyRecommendedSchool(current: school, recommended: recommended) {
            setSchool(recommended)
        }
    }
}
