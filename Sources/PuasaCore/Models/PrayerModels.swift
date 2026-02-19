// Models corresponding to api.ts types

public struct PrayerTimings: Codable, Sendable {
    public let fajr: String
    public let sunrise: String
    public let dhuhr: String
    public let asr: String
    public let sunset: String
    public let maghrib: String
    public let isha: String
    public let imsak: String
    public let midnight: String
    public let firstthird: String
    public let lastthird: String

    enum CodingKeys: String, CodingKey {
        case fajr = "Fajr"
        case sunrise = "Sunrise"
        case dhuhr = "Dhuhr"
        case asr = "Asr"
        case sunset = "Sunset"
        case maghrib = "Maghrib"
        case isha = "Isha"
        case imsak = "Imsak"
        case midnight = "Midnight"
        case firstthird = "Firstthird"
        case lastthird = "Lastthird"
    }
}

public struct HijriMonth: Codable, Sendable {
    public let number: Int
    public let en: String
    public let ar: String
}

public struct HijriWeekday: Codable, Sendable {
    public let en: String
    public let ar: String
}

public struct HijriDate: Codable, Sendable {
    public let date: String
    public let day: String
    public let month: HijriMonth
    public let year: String
    public let weekday: HijriWeekday
}

public struct GregorianMonth: Codable, Sendable {
    public let number: Int
    public let en: String
}

public struct GregorianWeekday: Codable, Sendable {
    public let en: String
}

public struct GregorianDate: Codable, Sendable {
    public let date: String
    public let day: String
    public let month: GregorianMonth
    public let year: String
    public let weekday: GregorianWeekday
}

public struct PrayerMethodInfo: Codable, Sendable {
    public let id: Int
    public let name: String
}

public enum SchoolInfo: Codable, Sendable {
    case object(id: Int, name: String)
    case string(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let str = try? container.decode(String.self) {
            self = .string(str)
        } else {
            struct SchoolObject: Codable {
                let id: Int
                let name: String
            }
            let obj = try container.decode(SchoolObject.self)
            self = .object(id: obj.id, name: obj.name)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .object(let id, let name):
            struct SchoolObject: Codable {
                let id: Int
                let name: String
            }
            try container.encode(SchoolObject(id: id, name: name))
        case .string(let s):
            try container.encode(s)
        }
    }
}

public struct PrayerMeta: Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let timezone: String
    public let method: PrayerMethodInfo
    public let school: SchoolInfo
}

public struct PrayerDateInfo: Codable, Sendable {
    public let readable: String
    public let timestamp: String
    public let hijri: HijriDate
    public let gregorian: GregorianDate
}

public struct PrayerData: Codable, Sendable {
    public let timings: PrayerTimings
    public let date: PrayerDateInfo
    public let meta: PrayerMeta
}

public struct CalculationMethodParams: Codable, Sendable {
    public let fajr: Double
    public let isha: IshaParam

    enum CodingKeys: String, CodingKey {
        case fajr = "Fajr"
        case isha = "Isha"
    }

    public enum IshaParam: Codable, Sendable {
        case number(Double)
        case string(String)

        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let d = try? container.decode(Double.self) {
                self = .number(d)
            } else {
                let s = try container.decode(String.self)
                self = .string(s)
            }
        }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .number(let d): try container.encode(d)
            case .string(let s): try container.encode(s)
            }
        }
    }
}

public struct CalculationMethod: Codable, Sendable {
    public let id: Int
    public let name: String
    public let params: CalculationMethodParams
}

public struct QiblaData: Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let direction: Double
}

// API envelope wrapper
struct APIEnvelope<T: Decodable>: Decodable {
    let code: Int
    let status: String
    let data: T
}
