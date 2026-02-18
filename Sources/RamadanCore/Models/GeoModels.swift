// Models corresponding to geo.ts types

public struct GeoLocation: Sendable {
    public let city: String
    public let country: String
    public let latitude: Double
    public let longitude: Double
    public let timezone: String

    public init(city: String, country: String, latitude: Double, longitude: Double, timezone: String) {
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.timezone = timezone
    }
}

public struct CityCountryGuess: Sendable {
    public let city: String
    public let country: String
    public let latitude: Double
    public let longitude: Double
    public let timezone: String?

    public init(city: String, country: String, latitude: Double, longitude: Double, timezone: String? = nil) {
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.timezone = timezone
    }
}
