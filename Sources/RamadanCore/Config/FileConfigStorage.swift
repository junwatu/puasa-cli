// FileConfigStorage — JSON file-based config storage (used by CLI)

import Foundation

public final class FileConfigStorage: ConfigStorage, @unchecked Sendable {
    private let configDir: URL?

    public init(configDir: URL? = nil) {
        self.configDir = configDir
    }

    // MARK: - Internal store model

    private struct Store: Codable {
        var city: String?
        var country: String?
        var latitude: Double?
        var longitude: Double?
        var method: Int?
        var school: Int?
        var timezone: String?
        var firstRozaDate: String?
    }

    // MARK: - File location

    private func fileURL() -> URL {
        if let dir = configDir {
            return dir.appendingPathComponent("ramadan-config.json")
        }
        if let envPath = ProcessInfo.processInfo.environment["RAMADAN_CLI_CONFIG_DIR"] {
            return URL(fileURLWithPath: envPath).appendingPathComponent("ramadan-config.json")
        }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("ramadan-cli")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("config.json")
    }

    // MARK: - Read / write

    private func load() -> Store {
        let url = fileURL()
        guard let data = try? Data(contentsOf: url),
              let store = try? JSONDecoder().decode(Store.self, from: data) else {
            return Store(method: defaultMethod, school: defaultSchool)
        }
        return store
    }

    private func save(_ store: Store) {
        let url = fileURL()
        if let data = try? JSONEncoder().encode(store) {
            try? data.write(to: url, options: .atomic)
        }
    }

    // MARK: - ConfigStorage

    public func loadLocation() -> StoredLocation {
        let s = load()
        return StoredLocation(city: s.city, country: s.country, latitude: s.latitude, longitude: s.longitude)
    }

    public func saveLocation(_ location: StoredLocation) {
        var s = load()
        if let city = location.city { s.city = city }
        if let country = location.country { s.country = country }
        if let lat = location.latitude { s.latitude = lat }
        if let lon = location.longitude { s.longitude = lon }
        save(s)
    }

    public func loadMethod() -> Int { load().method ?? defaultMethod }
    public func saveMethod(_ method: Int) {
        var s = load()
        s.method = method
        save(s)
    }

    public func loadSchool() -> Int { load().school ?? defaultSchool }
    public func saveSchool(_ school: Int) {
        var s = load()
        s.school = school
        save(s)
    }

    public func loadTimezone() -> String? { load().timezone }
    public func saveTimezone(_ timezone: String?) {
        guard let tz = timezone, !tz.isEmpty else { return }
        var s = load()
        s.timezone = tz
        save(s)
    }

    public func loadFirstRozaDate() -> String? { load().firstRozaDate }
    public func saveFirstRozaDate(_ date: String?) {
        var s = load()
        s.firstRozaDate = date
        save(s)
    }

    public func clearAll() {
        try? FileManager.default.removeItem(at: fileURL())
    }
}
