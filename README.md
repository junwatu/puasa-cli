# Ramadan CLI (Swift)

A Swift port of [ramadan-cli](https://github.com/AhmadAwais/ramadan-cli) — a terminal utility for displaying Sehar (Fajr) and Iftar (Maghrib) prayer times during Ramadan.

## Requirements

- macOS 14+
- Swift 5.9+

## Installation

### Build from source

```bash
git clone <repo-url>
cd ramadan-swift
swift build -c release
```

The binary is at `.build/release/ramadan`. Copy it to your PATH:

```bash
cp .build/release/ramadan /usr/local/bin/ramadan
```

### Using Swift Package Manager

Add `RamadanCore` as a dependency in your `Package.swift` to use the library in your own Swift project:

```swift
dependencies: [
    .package(url: "<repo-url>", from: "6.0.1"),
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "RamadanCore", package: "ramadan-swift"),
        ]
    ),
]
```

## CLI Usage

### Today's timings

```bash
# Auto-detect location
ramadan

# Specify a city
ramadan -c "Lahore"
ramadan -c "Malang, Indonesia"
ramadan -c "San Francisco"
```

### Full Ramadan month

```bash
ramadan -c "Lahore" --all
ramadan -c "Lahore" -a
```

### Specific roza day (1-30)

```bash
ramadan -c "Lahore" --number 15
ramadan -c "Lahore" -n 1
```

### Output formats

```bash
# Plain text (no ASCII banner)
ramadan -c "Lahore" --plain

# JSON (for scripting / AI agents)
ramadan -c "Lahore" --json
```

### Custom first roza date

```bash
# Set a custom start date
ramadan -c "Lahore" --first-roza-date 2025-03-01

# Clear the custom date
ramadan --clear-first-roza-date
```

### Configuration

Settings are saved to `~/Library/Application Support/ramadan-cli/config.json`.

```bash
# Save location
ramadan config --city Lahore --country Pakistan

# Save calculation method and school
ramadan config --method 1 --school 1

# Save coordinates and timezone
ramadan config --latitude 31.5 --longitude 74.3 --timezone Asia/Karachi

# View current config
ramadan config --show

# Clear all config
ramadan config --clear
```

### Reset

```bash
ramadan reset
```

## All Options

```
OPTIONS:
  -c, --city <city>       City name (e.g. "San Francisco", "Lahore")
  -a, --all               Show complete Ramadan month
  -n, --number <number>   Show a specific roza day (1-30)
  -p, --plain             Plain text output
  -j, --json              JSON output
  --first-roza-date       Set and use a custom first roza date (YYYY-MM-DD)
  --clear-first-roza-date Clear custom first roza date
  -v, --version           Show the version
  -h, --help              Show help information

SUBCOMMANDS:
  reset                   Clear saved configuration
  config                  Configure settings (non-interactive)
```

### Config subcommand options

```
  --city <city>           Save city
  --country <country>     Save country
  --latitude <lat>        Save latitude (-90 to 90)
  --longitude <lon>       Save longitude (-180 to 180)
  --method <id>           Save calculation method (0-23)
  --school <id>           Save school (0=Shafi, 1=Hanafi)
  --timezone <tz>         Save timezone (e.g., Asia/Karachi)
  --show                  Show current configuration
  --clear                 Clear saved configuration
```

## Library Usage (RamadanCore)

`RamadanCore` is a standalone Swift library with zero external dependencies. Use it in your own apps:

```swift
import RamadanCore

// Fetch today's prayer times by city
let data = try await fetchTimingsByCity(FetchByCityOptions(
    city: "Lahore",
    country: "Pakistan",
    method: 1,
    school: 1
))
print("Fajr: \(data.timings.fajr)")
print("Maghrib: \(data.timings.maghrib)")

// Fetch by coordinates
let coords = try await fetchTimingsByCoords(FetchByCoordsOptions(
    latitude: 31.5204,
    longitude: 74.3587,
    timezone: "Asia/Karachi"
))

// Fetch full Ramadan calendar (Hijri month 9)
let calendar = try await fetchHijriCalendarByCity(FetchHijriCalendarByCityOptions(
    city: "Lahore",
    country: "Pakistan",
    year: 1447,
    month: 9
))

// Geolocation
if let location = await guessLocation() {
    print("\(location.city), \(location.country)")
}

// Geocode a city name
if let guess = await guessCityCountry(query: "Malang") {
    print("\(guess.city), \(guess.country) (\(guess.latitude), \(guess.longitude))")
}

// Country-based recommendations
let method = getRecommendedMethod(country: "Indonesia")  // 20
let school = getRecommendedSchool(country: "Pakistan")    // 1 (Hanafi)

// Config persistence
setStoredLocation(StoredLocation(city: "Lahore", country: "Pakistan"))
setStoredMethod(1)
let settings = getStoredPrayerSettings()
```

## Calculation Methods

| ID | Name |
|----|------|
| 0  | Jafari (Shia Ithna-Ashari) |
| 1  | Karachi (Pakistan) |
| 2  | ISNA (North America) |
| 3  | MWL (Muslim World League) |
| 4  | Makkah (Umm al-Qura) |
| 5  | Egypt |
| 7  | Tehran (Shia) |
| 8  | Gulf Region |
| 9  | Kuwait |
| 10 | Qatar |
| 11 | Singapore |
| 12 | France |
| 13 | Turkey |
| 14 | Russia |
| 15 | Moonsighting Committee |
| 16 | Dubai |
| 17 | Malaysia (JAKIM) |
| 18 | Tunisia |
| 19 | Algeria |
| 20 | Indonesia |
| 21 | Morocco |
| 22 | Portugal |
| 23 | Jordan |

## Project Structure

```
Sources/
├── RamadanCore/              # Library (zero dependencies)
│   ├── Models/               # PrayerData, GeoLocation, etc.
│   ├── API/                  # Aladhan API client
│   ├── Geo/                  # IP geolocation + geocoding
│   └── Config/               # Persistent config + recommendations
└── RamadanCLI/               # CLI executable
    ├── RamadanCLI.swift      # Entry point (swift-argument-parser)
    ├── Commands/             # Ramadan + Config command logic
    └── UI/                   # Banner, ANSI colors
```

## License

MIT
