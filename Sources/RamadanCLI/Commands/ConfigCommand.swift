// Swift equivalent of commands/config.ts — non-interactive config management

import Foundation
import RamadanCore

public struct ConfigCommandOptions: Sendable {
    public let city: String?
    public let country: String?
    public let latitude: String?
    public let longitude: String?
    public let method: String?
    public let school: String?
    public let timezone: String?
    public let show: Bool
    public let clear: Bool

    public init(
        city: String? = nil, country: String? = nil,
        latitude: String? = nil, longitude: String? = nil,
        method: String? = nil, school: String? = nil,
        timezone: String? = nil, show: Bool = false, clear: Bool = false
    ) {
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.method = method
        self.school = school
        self.timezone = timezone
        self.show = show
        self.clear = clear
    }
}

private func parseDouble(_ value: String, min: Double, max: Double, label: String) throws -> Double {
    guard let d = Double(value), d >= min, d <= max else {
        throw ConfigCommandError.invalidValue(label)
    }
    return d
}

private func parseInt(_ value: String, min: Int, max: Int, label: String) throws -> Int {
    guard let i = Int(value), i >= min, i <= max else {
        throw ConfigCommandError.invalidValue(label)
    }
    return i
}

private func hasUpdateFlags(_ opts: ConfigCommandOptions) -> Bool {
    opts.city != nil || opts.country != nil ||
    opts.latitude != nil || opts.longitude != nil ||
    opts.method != nil || opts.school != nil ||
    opts.timezone != nil
}

private func printCurrentConfig() {
    let location = getStoredLocation()
    let settings = getStoredPrayerSettings()
    let firstRozaDate = getStoredFirstRozaDate()

    print(dim("Konfigurasi saat ini:"))
    if let city = location.city { print("  Kota: \(city)") }
    if let country = location.country { print("  Negara: \(country)") }
    if let lat = location.latitude { print("  Lintang: \(lat)") }
    if let lon = location.longitude { print("  Bujur: \(lon)") }
    print("  Metode: \(settings.method)")
    print("  Mazhab: \(settings.school)")
    if let tz = settings.timezone { print("  Zona Waktu: \(tz)") }
    if let d = firstRozaDate { print("  Tanggal Puasa Pertama: \(d)") }
}

public func runConfigCommand(_ opts: ConfigCommandOptions) throws {
    if opts.clear {
        clearRamadanConfig()
        print(green("Konfigurasi telah dihapus."))
        return
    }

    if opts.show {
        printCurrentConfig()
        return
    }

    guard hasUpdateFlags(opts) else {
        print(dim("Tidak ada pembaruan konfigurasi. Gunakan `ramadan config --show` untuk melihat."))
        return
    }

    var location = getStoredLocation()

    if let city = opts.city { location.city = city.trimmingCharacters(in: .whitespaces) }
    if let country = opts.country { location.country = country.trimmingCharacters(in: .whitespaces) }
    if let latStr = opts.latitude {
        location.latitude = try parseDouble(latStr, min: -90, max: 90, label: "latitude")
    }
    if let lonStr = opts.longitude {
        location.longitude = try parseDouble(lonStr, min: -180, max: 180, label: "longitude")
    }

    setStoredLocation(location)

    if let methodStr = opts.method {
        let method = try parseInt(methodStr, min: 0, max: 23, label: "method")
        setStoredMethod(method)
    }

    if let schoolStr = opts.school {
        let school = try parseInt(schoolStr, min: 0, max: 1, label: "school")
        setStoredSchool(school)
    }

    if let tz = opts.timezone {
        setStoredTimezone(tz.trimmingCharacters(in: .whitespaces))
    }

    print(green("Konfigurasi telah diperbarui."))
}

public enum ConfigCommandError: Error, LocalizedError {
    case invalidValue(String)

    public var errorDescription: String? {
        switch self {
        case .invalidValue(let label): return "\(label) tidak valid."
        }
    }
}
