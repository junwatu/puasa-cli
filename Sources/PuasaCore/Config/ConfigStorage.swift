// ConfigStorage — protocol for pluggable config backends (file, UserDefaults, etc.)

import Foundation

public let defaultMethod = 2
public let defaultSchool = 0

public protocol ConfigStorage: Sendable {
    func loadLocation() -> StoredLocation
    func saveLocation(_ location: StoredLocation)

    func loadMethod() -> Int
    func saveMethod(_ method: Int)

    func loadSchool() -> Int
    func saveSchool(_ school: Int)

    func loadTimezone() -> String?
    func saveTimezone(_ timezone: String?)

    func loadFirstRozaDate() -> String?
    func saveFirstRozaDate(_ date: String?)

    func clearAll()
}
