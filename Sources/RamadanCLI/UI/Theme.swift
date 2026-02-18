// Swift equivalent of ui/theme.ts — ANSI color helpers

import Foundation

public let moonEmoji = "🌙"

private let ramadanGreenRGB = "\u{1B}[38;2;128;240;151m"
private let ansiReset = "\u{1B}[0m"
private let ansiGreen = "\u{1B}[32m"
private let ansiDim = "\u{1B}[2m"
private let ansiYellow = "\u{1B}[33m"
private let ansiWhite = "\u{1B}[97m"
private let ansiBrightGreen = "\u{1B}[92m"

private func isColorSupported() -> Bool {
    guard let term = ProcessInfo.processInfo.environment["TERM"], term != "dumb" else { return false }
    return true
}

private func supportsTrueColor() -> Bool {
    let colorTerm = ProcessInfo.processInfo.environment["COLORTERM"]?.lowercased() ?? ""
    return colorTerm.contains("truecolor") || colorTerm.contains("24bit")
}

public func ramadanGreen(_ value: String) -> String {
    guard isColorSupported() else { return value }
    if supportsTrueColor() {
        return "\(ramadanGreenRGB)\(value)\(ansiReset)"
    }
    return "\(ansiGreen)\(value)\(ansiReset)"
}

public func dim(_ value: String) -> String {
    guard isColorSupported() else { return value }
    return "\(ansiDim)\(value)\(ansiReset)"
}

public func yellow(_ value: String) -> String {
    guard isColorSupported() else { return value }
    return "\(ansiYellow)\(value)\(ansiReset)"
}

public func white(_ value: String) -> String {
    guard isColorSupported() else { return value }
    return "\(ansiWhite)\(value)\(ansiReset)"
}

public func green(_ value: String) -> String {
    guard isColorSupported() else { return value }
    return "\(ansiBrightGreen)\(value)\(ansiReset)"
}
