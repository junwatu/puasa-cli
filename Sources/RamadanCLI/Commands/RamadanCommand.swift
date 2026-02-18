// Swift equivalent of commands/ramadan.ts — main ramadan display command logic

import Foundation
import RamadanCore

// MARK: - Data types

public struct RamadanRow: Codable, Sendable {
    public let roza: Int
    public let sehar: String
    public let iftar: String
    public let date: String
    public let hijri: String
}

public struct RamadanOutput: Codable, Sendable {
    public let mode: String  // "today" | "all" | "number"
    public let location: String
    public let hijriYear: Int
    public let rows: [RamadanRow]
}

public struct JsonErrorPayload: Codable {
    public let ok: Bool
    public let error: ErrorDetail

    public struct ErrorDetail: Codable {
        public let code: String
        public let message: String
    }
}

struct HighlightState {
    let current: String
    let next: String
    let countdown: String
}

enum RowAnnotationKind {
    case current, next
}

struct RamadanQuery {
    let address: String
    let city: String?
    let country: String?
    let latitude: Double?
    let longitude: Double?
    let method: Int?
    let school: Int?
    let timezone: String?
}

// MARK: - City alias

private let cityAliasMap: [String: String] = [
    "sf": "San Francisco",
]

public func normalizeCityAlias(_ city: String) -> String {
    let trimmed = city.trimmingCharacters(in: .whitespaces)
    return cityAliasMap[trimmed.lowercased()] ?? trimmed
}

// MARK: - Time formatting

public func to12HourTime(_ value: String) -> String {
    let clean = value.components(separatedBy: " ").first ?? value
    let parts = clean.components(separatedBy: ":")
    guard parts.count == 2,
          let hour = Int(parts[0]),
          let minute = Int(parts[1]),
          hour >= 0, hour <= 23, minute >= 0, minute <= 59 else {
        return clean
    }
    let period = hour >= 12 ? "PM" : "AM"
    let twelve = hour % 12 == 0 ? 12 : hour % 12
    return "\(twelve):\(String(format: "%02d", minute)) \(period)"
}

// MARK: - Date parsing

private func parseIsoDate(_ value: String) -> Date? {
    let fmt = DateFormatter()
    fmt.dateFormat = "yyyy-MM-dd"
    fmt.locale = Locale(identifier: "en_US_POSIX")
    return fmt.date(from: value)
}

private func parseGregorianDate(_ value: String) -> Date? {
    // Format: DD-MM-YYYY
    let fmt = DateFormatter()
    fmt.dateFormat = "dd-MM-yyyy"
    fmt.locale = Locale(identifier: "en_US_POSIX")
    return fmt.date(from: value)
}

private func addDays(to date: Date, days: Int) -> Date {
    Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
}

// MARK: - Roza number helpers

public func getRozaNumberFromStartDate(firstRozaDate: Date, targetDate: Date) -> Int {
    let cal = Calendar(identifier: .gregorian)
    let start = cal.startOfDay(for: firstRozaDate)
    let target = cal.startOfDay(for: targetDate)
    let diff = cal.dateComponents([.day], from: start, to: target).day ?? 0
    return diff + 1
}

private func getRozaNumberFromHijriDay(_ day: PrayerData) -> Int {
    return Int(day.date.hijri.day) ?? 1
}

// MARK: - Time countdown

private func parsePrayerTimeToMinutes(_ value: String) -> Int? {
    let clean = value.components(separatedBy: " ").first ?? value
    let parts = clean.components(separatedBy: ":")
    guard parts.count == 2,
          let hour = Int(parts[0]),
          let minute = Int(parts[1]),
          hour >= 0, hour <= 23, minute >= 0, minute <= 59 else { return nil }
    return hour * 60 + minute
}

private func formatCountdown(minutes: Int) -> String {
    let safe = max(minutes, 0)
    let hours = safe / 60
    let mins = safe % 60
    if hours == 0 { return "\(mins)m" }
    return "\(hours)h \(mins)m"
}

private func nowInTimezoneParts(timezone: String) -> (year: Int, month: Int, day: Int, minutes: Int)? {
    guard let tz = TimeZone(identifier: timezone) else { return nil }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = tz
    let now = Date()
    let parts = cal.dateComponents([.year, .month, .day, .hour, .minute], from: now)
    guard let y = parts.year, let mo = parts.month, let d = parts.day,
          let h = parts.hour, let mi = parts.minute else { return nil }
    return (y, mo, d, h * 60 + mi)
}

private let dayMs: Double = 24 * 60 * 60
private let minutesInDay = 24 * 60

private func getHighlightState(day: PrayerData) -> HighlightState? {
    let fmt = DateFormatter()
    fmt.dateFormat = "dd-MM-yyyy"
    fmt.locale = Locale(identifier: "en_US_POSIX")
    guard let dayDate = fmt.date(from: day.date.gregorian.date) else { return nil }

    guard let seharMinutes = parsePrayerTimeToMinutes(day.timings.fajr),
          let iftarMinutes = parsePrayerTimeToMinutes(day.timings.maghrib) else { return nil }

    guard let nowParts = nowInTimezoneParts(timezone: day.meta.timezone) else { return nil }

    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    let nowDate = cal.date(from: DateComponents(year: nowParts.year, month: nowParts.month, day: nowParts.day))!
    let targetDate = cal.startOfDay(for: dayDate)
    let dayDiff = cal.dateComponents([.day], from: nowDate, to: targetDate).day ?? 0

    if dayDiff > 0 {
        let minutesUntil = dayDiff * minutesInDay + (seharMinutes - nowParts.minutes)
        return HighlightState(current: "Sebelum hari puasa", next: "Sahur pertama", countdown: formatCountdown(minutes: minutesUntil))
    }

    if dayDiff < 0 { return nil }

    if nowParts.minutes < seharMinutes {
        return HighlightState(current: "Waktu sahur terbuka", next: "Puasa dimulai (Subuh)", countdown: formatCountdown(minutes: seharMinutes - nowParts.minutes))
    }

    if nowParts.minutes < iftarMinutes {
        return HighlightState(current: "Sedang berpuasa", next: "Berbuka", countdown: formatCountdown(minutes: iftarMinutes - nowParts.minutes))
    }

    let minutesUntilNextSehar = minutesInDay - nowParts.minutes + seharMinutes
    return HighlightState(current: "Waktu berbuka", next: "Sahur berikutnya", countdown: formatCountdown(minutes: minutesUntilNextSehar))
}

// MARK: - Row building

private func toRamadanRow(_ day: PrayerData, roza: Int) -> RamadanRow {
    RamadanRow(
        roza: roza,
        sehar: to12HourTime(day.timings.fajr),
        iftar: to12HourTime(day.timings.maghrib),
        date: day.date.readable,
        hijri: "\(day.date.hijri.day) \(day.date.hijri.month.en) \(day.date.hijri.year)"
    )
}

// MARK: - Table printing

private func printTable(_ rows: [RamadanRow], annotations: [Int: RowAnnotationKind] = [:]) {
    let headers = ["Puasa", "Sahur", "Berbuka", "Tanggal", "Hijriah"]
    let widths = [6, 8, 8, 14, 20]

    func pad(_ value: String, width: Int) -> String {
        value.padding(toLength: max(value.count, width), withPad: " ", startingAt: 0)
    }

    func line(_ cols: [String]) -> String {
        cols.enumerated().map { pad($1, width: widths[$0]) }.joined(separator: "  ")
    }

    let header = line(headers)
    let divider = String(repeating: "-", count: header.count)

    print(dim("  \(header)"))
    print(dim("  \(divider)"))

    for row in rows {
        let rowLine = line(["\(row.roza)", row.sehar, row.iftar, row.date, row.hijri])
        if let kind = annotations[row.roza] {
            let label: String
            switch kind {
            case .current: label = green("← hari ini")
            case .next: label = yellow("← berikutnya")
            }
            print("  \(rowLine)  \(label)")
        } else {
            print("  \(rowLine)")
        }
    }
}

// MARK: - Text output

private func printTextOutput(_ output: RamadanOutput, plain: Bool, highlight: HighlightState?, annotations: [Int: RowAnnotationKind] = [:]) {
    let title: String
    switch output.mode {
    case "all":    title = "Ramadan \(output.hijriYear) (Semua Hari)"
    case "number": title = "Puasa ke-\(output.rows.first?.roza ?? 0) Sahur/Berbuka"
    default:       title = "Sahur/Berbuka Hari Ini"
    }

    print(plain ? "RAMADAN CLI" : getBanner())
    print(ramadanGreen("  \(title)"))
    print(dim("  📍 \(output.location)"))
    print("")
    printTable(output.rows, annotations: annotations)
    print("")
    if let h = highlight {
        print("  \(ramadanGreen("Status:")) \(white(h.current))")
        print("  \(ramadanGreen("Berikutnya:")) \(white(h.next)) dalam \(yellow(h.countdown))")
        print("")
    }
    print(dim("  Sahur menggunakan waktu Subuh. Berbuka menggunakan waktu Maghrib."))
    print("")
}

// MARK: - Error handling

public func getJsonErrorCode(_ message: String) -> String {
    if message.hasPrefix("Invalid first roza date") { return "INVALID_FIRST_ROZA_DATE" }
    if message.contains("Use either --all or --number") { return "INVALID_FLAG_COMBINATION" }
    if message.hasPrefix("Could not fetch prayer times.") { return "PRAYER_TIMES_FETCH_FAILED" }
    if message.hasPrefix("Could not fetch Ramadan calendar.") { return "RAMADAN_CALENDAR_FETCH_FAILED" }
    if message.hasPrefix("Could not detect location.") { return "LOCATION_DETECTION_FAILED" }
    if message.hasPrefix("Could not find roza") { return "ROZA_NOT_FOUND" }
    if message == "unknown error" { return "UNKNOWN_ERROR" }
    return "RAMADAN_CLI_ERROR"
}

public func toJsonErrorPayload(error: Error) -> JsonErrorPayload {
    let message = error.localizedDescription
    return JsonErrorPayload(ok: false, error: .init(code: getJsonErrorCode(message), message: message))
}

// MARK: - Query resolution

private func withStoredSettings(query: RamadanQuery) -> RamadanQuery {
    let settings = getStoredPrayerSettings()
    return RamadanQuery(
        address: query.address,
        city: query.city,
        country: query.country,
        latitude: query.latitude,
        longitude: query.longitude,
        method: settings.method,
        school: settings.school,
        timezone: settings.timezone
    )
}

private func withCountryAwareSettings(query: RamadanQuery, country: String, cityTimezone: String? = nil) -> RamadanQuery {
    let settings = getStoredPrayerSettings()

    var method = settings.method
    if let recommended = getRecommendedMethod(country: country),
       shouldApplyRecommendedMethod(current: settings.method, recommended: recommended) {
        method = recommended
    }

    var school = settings.school
    let recommendedSchool = getRecommendedSchool(country: country)
    if shouldApplyRecommendedSchool(current: settings.school, recommended: recommendedSchool) {
        school = recommendedSchool
    }

    let tz = cityTimezone ?? settings.timezone
    return RamadanQuery(
        address: query.address,
        city: query.city,
        country: query.country,
        latitude: query.latitude,
        longitude: query.longitude,
        method: method,
        school: school,
        timezone: tz
    )
}

private func getStoredQuery() -> RamadanQuery? {
    guard hasStoredLocation() else { return nil }
    let loc = getStoredLocation()

    if let city = loc.city, let country = loc.country {
        let q = RamadanQuery(
            address: "\(city), \(country)",
            city: city,
            country: country,
            latitude: loc.latitude,
            longitude: loc.longitude,
            method: nil, school: nil, timezone: nil
        )
        return withStoredSettings(query: q)
    }

    if let lat = loc.latitude, let lon = loc.longitude {
        let q = RamadanQuery(
            address: "\(lat), \(lon)",
            city: nil, country: nil,
            latitude: lat, longitude: lon,
            method: nil, school: nil, timezone: nil
        )
        return withStoredSettings(query: q)
    }

    return nil
}

private func resolveQueryFromCityInput(_ city: String) async -> RamadanQuery {
    let normalized = normalizeCityAlias(city)

    // Try "City, Country" format
    let parts = normalized.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    if parts.count >= 2 {
        let parsedCity = normalizeCityAlias(parts[0])
        let parsedCountry = parts.dropFirst().joined(separator: ", ").trimmingCharacters(in: .whitespaces)
        if !parsedCity.isEmpty && !parsedCountry.isEmpty {
            let q = RamadanQuery(address: "\(parsedCity), \(parsedCountry)", city: parsedCity, country: parsedCountry, latitude: nil, longitude: nil, method: nil, school: nil, timezone: nil)
            return withCountryAwareSettings(query: q, country: parsedCountry)
        }
    }

    // Try geocoding
    if let guessed = await guessCityCountry(query: normalized) {
        let q = RamadanQuery(
            address: "\(guessed.city), \(guessed.country)",
            city: guessed.city,
            country: guessed.country,
            latitude: guessed.latitude,
            longitude: guessed.longitude,
            method: nil, school: nil, timezone: nil
        )
        return withCountryAwareSettings(query: q, country: guessed.country, cityTimezone: guessed.timezone)
    }

    return withStoredSettings(query: RamadanQuery(address: normalized, city: nil, country: nil, latitude: nil, longitude: nil, method: nil, school: nil, timezone: nil))
}

private func resolveQuery(city: String?, allowInteractiveSetup: Bool) async throws -> RamadanQuery {
    if let city = city {
        return await resolveQueryFromCityInput(city)
    }

    if let stored = getStoredQuery() { return stored }

    let guessed = await guessLocation()
    guard let guessed = guessed else {
        throw RamadanCommandError.locationDetectionFailed
    }
    saveAutoDetectedSetup(guessed)
    return withStoredSettings(query: RamadanQuery(
        address: "\(guessed.city), \(guessed.country)",
        city: guessed.city,
        country: guessed.country,
        latitude: guessed.latitude,
        longitude: guessed.longitude,
        method: nil, school: nil, timezone: nil
    ))
}

// MARK: - Fetching

private func fetchRamadanDay(_ query: RamadanQuery, date: Date? = nil) async throws -> PrayerData {
    var errors: [String] = []

    if let data = try? await fetchTimingsByAddress(FetchByAddressOptions(address: query.address, method: query.method, school: query.school, date: date)) {
        return data
    } else {
        errors.append("timingsByAddress failed")
    }

    if let city = query.city, let country = query.country {
        if let data = try? await fetchTimingsByCity(FetchByCityOptions(city: city, country: country, method: query.method, school: query.school, date: date)) {
            return data
        } else {
            errors.append("timingsByCity failed")
        }
    }

    if let lat = query.latitude, let lon = query.longitude {
        if let data = try? await fetchTimingsByCoords(FetchByCoordsOptions(latitude: lat, longitude: lon, method: query.method, school: query.school, timezone: query.timezone, date: date)) {
            return data
        } else {
            errors.append("timingsByCoords failed")
        }
    }

    throw RamadanCommandError.prayerTimesFetchFailed(errors.joined(separator: " | "))
}

private func fetchRamadanCalendar(_ query: RamadanQuery, year: Int) async throws -> [PrayerData] {
    var errors: [String] = []

    if let data = try? await fetchHijriCalendarByAddress(FetchHijriCalendarByAddressOptions(address: query.address, year: year, month: 9, method: query.method, school: query.school)) {
        return data
    } else {
        errors.append("hijriCalendarByAddress failed")
    }

    if let city = query.city, let country = query.country {
        if let data = try? await fetchHijriCalendarByCity(FetchHijriCalendarByCityOptions(city: city, country: country, year: year, month: 9, method: query.method, school: query.school)) {
            return data
        } else {
            errors.append("hijriCalendarByCity failed")
        }
    }

    throw RamadanCommandError.calendarFetchFailed(errors.joined(separator: " | "))
}

private func fetchCustomRamadanDays(_ query: RamadanQuery, firstRozaDate: Date) async throws -> [PrayerData] {
    let days = (0..<30).map { addDays(to: firstRozaDate, days: $0) }
    return try await withThrowingTaskGroup(of: (Int, PrayerData).self) { group in
        for (index, day) in days.enumerated() {
            group.addTask { (index, try await fetchRamadanDay(query, date: day)) }
        }
        var results = [(Int, PrayerData)]()
        for try await result in group { results.append(result) }
        return results.sorted { $0.0 < $1.0 }.map { $0.1 }
    }
}

// MARK: - Target year

public func getTargetRamadanYear(today: PrayerData) -> Int {
    let hijriYear = Int(today.date.hijri.year) ?? 1446
    let hijriMonth = today.date.hijri.month.number
    return hijriMonth > 9 ? hijriYear + 1 : hijriYear
}

// MARK: - Row annotations for --all mode

private func getAllModeRowAnnotations(today: PrayerData, todayGregorianDate: Date, targetYear: Int, configuredFirstRozaDate: Date?) -> [Int: RowAnnotationKind] {
    var annotations: [Int: RowAnnotationKind] = [:]

    if let firstRoza = configuredFirstRozaDate {
        let currentRoza = getRozaNumberFromStartDate(firstRozaDate: firstRoza, targetDate: todayGregorianDate)
        if currentRoza < 1 {
            if 1 >= 1 && 1 <= 30 { annotations[1] = .next }
        } else {
            if currentRoza >= 1 && currentRoza <= 30 { annotations[currentRoza] = .current }
            if currentRoza + 1 >= 1 && currentRoza + 1 <= 30 { annotations[currentRoza + 1] = .next }
        }
        return annotations
    }

    let todayHijriYear = Int(today.date.hijri.year) ?? 0
    let isRamadanNow = today.date.hijri.month.number == 9 && todayHijriYear == targetYear
    if !isRamadanNow {
        annotations[1] = .next
        return annotations
    }

    let currentRoza = getRozaNumberFromHijriDay(today)
    if currentRoza >= 1 && currentRoza <= 30 { annotations[currentRoza] = .current }
    if currentRoza + 1 >= 1 && currentRoza + 1 <= 30 { annotations[currentRoza + 1] = .next }
    return annotations
}

// MARK: - First roza date config

private func getConfiguredFirstRozaDate(firstRozaDate: String?, clearFirstRozaDate: Bool) throws -> Date? {
    if clearFirstRozaDate {
        clearStoredFirstRozaDate()
        return nil
    }
    if let dateStr = firstRozaDate {
        guard let parsed = parseIsoDate(dateStr) else {
            throw RamadanCommandError.invalidFirstRozaDate
        }
        try setStoredFirstRozaDate(dateStr)
        return parsed
    }
    if let stored = getStoredFirstRozaDate(), let parsed = parseIsoDate(stored) {
        return parsed
    }
    return nil
}

// MARK: - Errors

public enum RamadanCommandError: Error, LocalizedError {
    case invalidFirstRozaDate
    case bothAllAndNumber
    case locationDetectionFailed
    case prayerTimesFetchFailed(String)
    case calendarFetchFailed(String)
    case rozaNotFound(Int)
    case parseError(String)

    public var errorDescription: String? {
        switch self {
        case .invalidFirstRozaDate: return "Tanggal puasa pertama tidak valid. Gunakan format YYYY-MM-DD."
        case .bothAllAndNumber: return "Gunakan --all atau --number, tidak keduanya."
        case .locationDetectionFailed: return "Tidak dapat mendeteksi lokasi. Masukkan kota seperti `ramadan -c \"Malang\"`."
        case .prayerTimesFetchFailed(let detail): return "Tidak dapat mengambil jadwal sholat. \(detail)"
        case .calendarFetchFailed(let detail): return "Tidak dapat mengambil kalender Ramadan. \(detail)"
        case .rozaNotFound(let n): return "Tidak dapat menemukan jadwal puasa ke-\(n)."
        case .parseError(let msg): return msg
        }
    }
}

// MARK: - Command options

public struct RamadanCommandOptions: Sendable {
    public let city: String?
    public let all: Bool
    public let rozaNumber: Int?
    public let plain: Bool
    public let json: Bool
    public let firstRozaDate: String?
    public let clearFirstRozaDate: Bool

    public init(city: String? = nil, all: Bool = false, rozaNumber: Int? = nil, plain: Bool = false, json: Bool = false, firstRozaDate: String? = nil, clearFirstRozaDate: Bool = false) {
        self.city = city
        self.all = all
        self.rozaNumber = rozaNumber
        self.plain = plain
        self.json = json
        self.firstRozaDate = firstRozaDate
        self.clearFirstRozaDate = clearFirstRozaDate
    }
}

// MARK: - Main command

public func runRamadanCommand(_ opts: RamadanCommandOptions) async {
    do {
        let configuredFirstRozaDate = try getConfiguredFirstRozaDate(
            firstRozaDate: opts.firstRozaDate,
            clearFirstRozaDate: opts.clearFirstRozaDate
        )

        let query = try await resolveQuery(city: opts.city, allowInteractiveSetup: !opts.json)

        if !opts.json { fputs("Mengambil jadwal Ramadan...\n", stderr) }

        let today = try await fetchRamadanDay(query)

        guard let todayGregorianDate = parseGregorianDate(today.date.gregorian.date) else {
            throw RamadanCommandError.parseError("Tidak dapat memproses tanggal Masehi dari respons sholat.")
        }

        let targetYear = getTargetRamadanYear(today: today)

        if opts.all && opts.rozaNumber != nil {
            throw RamadanCommandError.bothAllAndNumber
        }

        // MARK: --number mode
        if let rozaNumber = opts.rozaNumber {
            let (row, selectedDay, hijriYear): (RamadanRow, PrayerData, Int)

            if let firstRozaDate = configuredFirstRozaDate {
                let customDays = try await fetchCustomRamadanDays(query, firstRozaDate: firstRozaDate)
                guard rozaNumber >= 1 && rozaNumber <= customDays.count else {
                    throw RamadanCommandError.rozaNotFound(rozaNumber)
                }
                let day = customDays[rozaNumber - 1]
                row = toRamadanRow(day, roza: rozaNumber)
                selectedDay = day
                hijriYear = Int(day.date.hijri.year) ?? targetYear
            } else {
                let calendar = try await fetchRamadanCalendar(query, year: targetYear)
                guard rozaNumber >= 1 && rozaNumber <= calendar.count else {
                    throw RamadanCommandError.rozaNotFound(rozaNumber)
                }
                let day = calendar[rozaNumber - 1]
                row = toRamadanRow(day, roza: rozaNumber)
                selectedDay = day
                hijriYear = Int(day.date.hijri.year) ?? targetYear
            }

            let output = RamadanOutput(mode: "number", location: query.address, hijriYear: hijriYear, rows: [row])
            if opts.json {
                printJSON(output)
                return
            }
            printTextOutput(output, plain: opts.plain, highlight: getHighlightState(day: selectedDay))
            return
        }

        // MARK: today mode
        if !opts.all {
            var row: RamadanRow?
            var outputHijriYear = targetYear
            var highlightDay: PrayerData?

            if let firstRozaDate = configuredFirstRozaDate {
                let rozaNumber = getRozaNumberFromStartDate(firstRozaDate: firstRozaDate, targetDate: todayGregorianDate)
                if rozaNumber < 1 {
                    let firstRozaDay = try await fetchRamadanDay(query, date: firstRozaDate)
                    row = toRamadanRow(firstRozaDay, roza: 1)
                    highlightDay = firstRozaDay
                    outputHijriYear = Int(firstRozaDay.date.hijri.year) ?? targetYear
                } else {
                    row = toRamadanRow(today, roza: rozaNumber)
                    highlightDay = today
                    outputHijriYear = Int(today.date.hijri.year) ?? targetYear
                }
            } else {
                if today.date.hijri.month.number == 9 {
                    row = toRamadanRow(today, roza: getRozaNumberFromHijriDay(today))
                    highlightDay = today
                } else {
                    let calendar = try await fetchRamadanCalendar(query, year: targetYear)
                    guard let firstDay = calendar.first else {
                        throw RamadanCommandError.parseError("Tidak dapat menemukan hari pertama Ramadan.")
                    }
                    row = toRamadanRow(firstDay, roza: 1)
                    highlightDay = firstDay
                    outputHijriYear = Int(firstDay.date.hijri.year) ?? targetYear
                }
            }

            guard let finalRow = row else {
                throw RamadanCommandError.parseError("Tidak dapat menentukan nomor puasa.")
            }

            let output = RamadanOutput(mode: "today", location: query.address, hijriYear: outputHijriYear, rows: [finalRow])
            if opts.json {
                printJSON(output)
                return
            }
            printTextOutput(output, plain: opts.plain, highlight: getHighlightState(day: highlightDay ?? today))
            return
        }

        // MARK: --all mode
        var rows: [RamadanRow] = []
        var hijriYear = targetYear

        if let firstRozaDate = configuredFirstRozaDate {
            let customDays = try await fetchCustomRamadanDays(query, firstRozaDate: firstRozaDate)
            rows = customDays.enumerated().map { toRamadanRow($1, roza: $0 + 1) }
            if let first = customDays.first { hijriYear = Int(first.date.hijri.year) ?? targetYear }
        } else {
            let calendar = try await fetchRamadanCalendar(query, year: targetYear)
            rows = calendar.enumerated().map { toRamadanRow($1, roza: $0 + 1) }
        }

        let output = RamadanOutput(mode: "all", location: query.address, hijriYear: hijriYear, rows: rows)
        let annotations = getAllModeRowAnnotations(
            today: today,
            todayGregorianDate: todayGregorianDate,
            targetYear: targetYear,
            configuredFirstRozaDate: configuredFirstRozaDate
        )

        if opts.json {
            printJSON(output)
            return
        }
        printTextOutput(output, plain: opts.plain, highlight: getHighlightState(day: today), annotations: annotations)

    } catch {
        if opts.json {
            let payload = toJsonErrorPayload(error: error)
            if let data = try? JSONEncoder().encode(payload), let str = String(data: data, encoding: .utf8) {
                fputs("\(str)\n", stderr)
            }
            exit(1)
        }
        fputs("Kesalahan: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

private func printJSON<T: Encodable>(_ value: T) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(value), let str = String(data: data, encoding: .utf8) {
        print(str)
    }
}
