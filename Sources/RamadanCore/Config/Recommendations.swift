// Swift equivalent of recommendations.ts — country-based method/school mappings

private let countryMethodMap: [String: Int] = [
    "United States": 2, "USA": 2, "US": 2,
    "Canada": 2, "Mexico": 2,
    "Pakistan": 1, "Bangladesh": 1, "India": 1, "Afghanistan": 1,
    "United Kingdom": 3, "UK": 3, "Germany": 3, "Netherlands": 3,
    "Belgium": 3, "Sweden": 3, "Norway": 3, "Denmark": 3,
    "Finland": 3, "Austria": 3, "Switzerland": 3, "Poland": 3,
    "Italy": 3, "Spain": 3, "Greece": 3, "Japan": 3, "China": 3,
    "South Korea": 3, "Australia": 3, "New Zealand": 3, "South Africa": 3,
    "Saudi Arabia": 4, "Yemen": 4, "Oman": 4, "Bahrain": 4,
    "Egypt": 5, "Syria": 5, "Lebanon": 5, "Palestine": 5,
    "Jordan": 5, "Iraq": 5, "Libya": 5, "Sudan": 5,
    "Iran": 7,
    "Kuwait": 9,
    "Qatar": 10,
    "Singapore": 11,
    "France": 12,
    "Turkey": 13, "Türkiye": 13,
    "Russia": 14,
    "United Arab Emirates": 16, "UAE": 16,
    "Malaysia": 17, "Brunei": 17,
    "Tunisia": 18,
    "Algeria": 19,
    "Indonesia": 20,
    "Morocco": 21,
    "Portugal": 22,
]

private let hanafiCountries: Set<String> = [
    "Pakistan", "Bangladesh", "India", "Afghanistan",
    "Turkey", "Türkiye", "Iraq", "Syria", "Jordan", "Palestine",
    "Kazakhstan", "Uzbekistan", "Tajikistan", "Turkmenistan", "Kyrgyzstan",
]

/// Returns the recommended calculation method ID for a given country, or nil if unknown.
public func getRecommendedMethod(country: String) -> Int? {
    if let direct = countryMethodMap[country] { return direct }
    let lower = country.lowercased()
    return countryMethodMap.first(where: { $0.key.lowercased() == lower })?.value
}

/// Returns the recommended school for a given country.
/// 1 = Hanafi, 0 = Shafi (default)
public func getRecommendedSchool(country: String) -> Int {
    if hanafiCountries.contains(country) { return 1 }
    let lower = country.lowercased()
    if hanafiCountries.contains(where: { $0.lowercased() == lower }) { return 1 }
    return 0
}
