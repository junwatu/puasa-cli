# Puasa CLI

A Swift-based terminal utility for displaying Sahur (Fajr) and Iftar (Maghrib) prayer times during Ramadan. Inspired by [ramadan-cli](https://github.com/AhmadAwais/ramadan-cli).

## Requirements

- macOS 14+
- Swift 5.9+

## Installation

### Build from source

```bash
git clone git@github.com:junwatu/puasa-cli.git
cd puasa-cli
swift build -c release
```

The binary is at `.build/release/puasa`. Copy it to your PATH:

```bash
cp .build/release/puasa /usr/local/bin/puasa
```

### Using Swift Package Manager

Add `PuasaCore` as a dependency in your `Package.swift` to use the library in your own Swift project:

```swift
dependencies: [
    .package(url: "https://github.com/junwatu/puasa-cli.git", from: "6.0.1"),
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "PuasaCore", package: "puasa-cli"),
        ]
    ),
]
```

## CLI Usage

### Today's timings

```bash
# Auto-detect location
puasa

# Specify a city
puasa -c "Lahore"
puasa -c "Malang, Indonesia"
puasa -c "San Francisco"
```

### Full Ramadan month

```bash
puasa -c "Lahore" --all
puasa -c "Lahore" -a
```

### Specific roza day (1-30)

```bash
puasa -c "Lahore" --number 15
puasa -c "Lahore" -n 1
```

### Output formats

```bash
# Plain text (no ASCII banner)
puasa -c "Lahore" --plain

# JSON (for scripting / AI agents)
puasa -c "Lahore" --json
```

### Custom first roza date

```bash
# Set a custom start date
puasa -c "Lahore" --first-roza-date 2025-03-01

# Clear the custom date
puasa --clear-first-roza-date
```

### Configuration

Settings are saved to `~/Library/Application Support/puasa-cli/puasa-config.json`.

```bash
# Save location
puasa config --city Lahore --country Pakistan

# Save calculation method and school
puasa config --method 1 --school 1

# Save coordinates and timezone
puasa config --latitude 31.5 --longitude 74.3 --timezone Asia/Karachi

# View current config
puasa config --show

# Clear all config
puasa config --clear
```

### Reset

```bash
puasa reset
```

## All Options

```
OPTIONS:
  -c, --city <city>       Nama kota (contoh: "San Francisco", "Lahore")
  -a, --all               Tampilkan seluruh bulan Ramadan
  -n, --number <number>   Tampilkan hari puasa tertentu (1-30)
  -p, --plain             Tampilan teks polos
  -j, --json              Keluaran JSON
  --first-roza-date       Atur tanggal puasa pertama kustom (YYYY-MM-DD)
  --clear-first-roza-date Hapus tanggal puasa pertama kustom
  -v, --version           Show the version
  -h, --help              Show help information

SUBCOMMANDS:
  reset                   Hapus konfigurasi Puasa CLI yang tersimpan
  config                  Atur pengaturan Puasa CLI (non-interaktif)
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

## Library Usage (PuasaCore)

`PuasaCore` is a standalone Swift library with zero external dependencies. Use it in your own apps:

```swift
import PuasaCore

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

### SwiftUI Integration

`PuasaCore` includes an `@Observable` config manager for SwiftUI apps:

```swift
import PuasaCore

@State private var config = PuasaConfigManager(
    storage: UserDefaultsConfigStorage()
)

// SwiftUI auto-tracks config.location, config.method, etc.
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
├── PuasaCore/                # Library (zero dependencies)
│   ├── Models/               # PrayerData, GeoLocation, etc.
│   ├── API/                  # Aladhan API client
│   ├── Geo/                  # IP geolocation + geocoding
│   └── Config/               # Persistent config + recommendations
└── PuasaCLI/                 # CLI executable
    ├── PuasaCLI.swift        # Entry point (swift-argument-parser)
    ├── Commands/             # Puasa + Config command logic
    └── UI/                   # Banner, ANSI colors
```

## License

MIT
