// Swift equivalent of ui/banner.ts — ASCII banner

import Foundation

private let ansiShadow = """
██████╗  █████╗ ███╗   ███╗ █████╗ ██████╗  █████╗ ███╗   ██╗
██╔══██╗██╔══██╗████╗ ████║██╔══██╗██╔══██╗██╔══██╗████╗  ██║
██████╔╝███████║██╔████╔██║███████║██║  ██║███████║██╔██╗ ██║
██╔══██╗██╔══██║██║╚██╔╝██║██╔══██║██║  ██║██╔══██║██║╚██╗██║
██║  ██║██║  ██║██║ ╚═╝ ██║██║  ██║██████╔╝██║  ██║██║ ╚████║
╚═╝  ╚═╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝  ╚═╝╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝
"""

private let ansiCompact = """
██████  █████  ███    ███  █████  ██████   █████  ███    ██
██   ██ ██   ██ ████  ████ ██   ██ ██   ██ ██   ██ ████   ██
██████  ███████ ██ ████ ██ ███████ ██   ██ ███████ ██ ██  ██
██   ██ ██   ██ ██  ██  ██ ██   ██ ██   ██ ██   ██ ██  ██ ██
██   ██ ██   ██ ██      ██ ██   ██ ██████  ██   ██ ██   ████
"""

private let tagLine = "Sahur • Berbuka • Jadwal Ramadan"

public func getBanner() -> String {
    // Detect terminal width via ioctl; fall back to 80
    var width = 80
    if let cols = ProcessInfo.processInfo.environment["COLUMNS"], let w = Int(cols) {
        width = w
    }

    let art = width >= 120 ? ansiShadow : ansiCompact
    let artColor = ramadanGreen(art)
    let lead = ramadanGreen("  \(moonEmoji) Ramadan CLI")
    let tag = dim("  \(tagLine)")
    return "\n\(artColor)\n\(lead)\n\(tag)\n"
}
