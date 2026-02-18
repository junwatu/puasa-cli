import Testing
@testable import RamadanCore

// MARK: - Recommendations tests

@Test func knownCountryMethods() {
    #expect(getRecommendedMethod(country: "Pakistan") == 1)
    #expect(getRecommendedMethod(country: "United States") == 2)
    #expect(getRecommendedMethod(country: "Saudi Arabia") == 4)
    #expect(getRecommendedMethod(country: "Turkey") == 13)
    #expect(getRecommendedMethod(country: "Unknown Country") == nil)
}

@Test func caseInsensitiveMethodLookup() {
    #expect(getRecommendedMethod(country: "pakistan") == 1)
    #expect(getRecommendedMethod(country: "UNITED STATES") == 2)
}

@Test func schoolHanafi() {
    #expect(getRecommendedSchool(country: "Pakistan") == 1)
    #expect(getRecommendedSchool(country: "Turkey") == 1)
    #expect(getRecommendedSchool(country: "India") == 1)
}

@Test func schoolShafi() {
    #expect(getRecommendedSchool(country: "United States") == 0)
    #expect(getRecommendedSchool(country: "Egypt") == 0)
    #expect(getRecommendedSchool(country: "Unknown") == 0)
}

// MARK: - Config tests

@Test func shouldApplyRecommendedMethodTests() {
    #expect(RamadanCore.shouldApplyRecommendedMethod(current: 2, recommended: 1) == true)
    #expect(RamadanCore.shouldApplyRecommendedMethod(current: 1, recommended: 1) == true)
    #expect(RamadanCore.shouldApplyRecommendedMethod(current: 5, recommended: 1) == false)
}

@Test func shouldApplyRecommendedSchoolTests() {
    #expect(RamadanCore.shouldApplyRecommendedSchool(current: 0, recommended: 1) == true)
    #expect(RamadanCore.shouldApplyRecommendedSchool(current: 1, recommended: 1) == true)
    #expect(RamadanCore.shouldApplyRecommendedSchool(current: 1, recommended: 0) == false)
}

@Test func configPersistenceTest() throws {
    let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    setenv("RAMADAN_CLI_CONFIG_DIR", tmpDir.path, 1)
    defer {
        unsetenv("RAMADAN_CLI_CONFIG_DIR")
        try? FileManager.default.removeItem(at: tmpDir)
    }

    setStoredMethod(5)
    setStoredSchool(1)
    setStoredLocation(StoredLocation(city: "Lahore", country: "Pakistan", latitude: 31.5, longitude: 74.3))

    let settings = getStoredPrayerSettings()
    #expect(settings.method == 5)
    #expect(settings.school == 1)

    let loc = getStoredLocation()
    #expect(loc.city == "Lahore")
    #expect(loc.country == "Pakistan")
    #expect(loc.latitude == 31.5)

    clearRamadanConfig()
    #expect(hasStoredLocation() == false)
}

@Test func firstRozaDateValidationTest() throws {
    let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    setenv("RAMADAN_CLI_CONFIG_DIR", tmpDir.path, 1)
    defer {
        unsetenv("RAMADAN_CLI_CONFIG_DIR")
        try? FileManager.default.removeItem(at: tmpDir)
    }

    try setStoredFirstRozaDate("2025-03-01")
    #expect(getStoredFirstRozaDate() == "2025-03-01")

    #expect(throws: (any Error).self) {
        try setStoredFirstRozaDate("01-03-2025")
    }
}
