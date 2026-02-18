// Swift equivalent of cli.ts — CLI entry point using Swift ArgumentParser

import ArgumentParser
import Foundation
import RamadanCore

// MARK: - Root command

@available(macOS 10.15, macCatalyst 13, iOS 13, tvOS 13, watchOS 6, *)
@main
struct RamadanCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ramadan",
        abstract: "Ramadan CLI untuk jadwal Sahur dan Berbuka",
        version: "6.0.1",
        subcommands: [ResetCommand.self, ConfigCLICommand.self],
        defaultSubcommand: nil
    )

    @Option(name: [.short, .long], help: "Nama kota (contoh: \"Malang\", \"Jakarta\")")
    var city: String?

    @Flag(name: [.short, .long], help: "Tampilkan seluruh bulan Ramadan")
    var all: Bool = false

    @Option(name: [.short, .long], help: "Tampilkan hari puasa tertentu (1-30)")
    var number: Int?

    @Flag(name: [.short, .long], help: "Tampilan teks polos")
    var plain: Bool = false

    @Flag(name: [.short, .long], help: "Keluaran JSON")
    var json: Bool = false

    @Option(name: .customLong("first-roza-date"), help: "Atur tanggal puasa pertama kustom (YYYY-MM-DD)")
    var firstRozaDate: String?

    @Flag(name: .customLong("clear-first-roza-date"), help: "Hapus tanggal puasa pertama kustom")
    var clearFirstRozaDate: Bool = false

    mutating func run() async throws {
        // Validate roza number range
        if let n = number, (n < 1 || n > 30) {
            throw ValidationError("Nomor puasa harus antara 1 dan 30.")
        }

        let opts = RamadanCommandOptions(
            city: city,
            all: all,
            rozaNumber: number,
            plain: plain,
            json: json,
            firstRozaDate: firstRozaDate,
            clearFirstRozaDate: clearFirstRozaDate
        )
        await runRamadanCommand(opts)
    }
}

// MARK: - Reset subcommand

struct ResetCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "reset",
        abstract: "Hapus konfigurasi Ramadan CLI yang tersimpan"
    )

    mutating func run() throws {
        clearRamadanConfig()
        print("Konfigurasi telah direset.")
    }
}

// MARK: - Config subcommand

struct ConfigCLICommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "Atur pengaturan Ramadan CLI (non-interaktif)"
    )

    @Option(help: "Simpan kota")
    var city: String?

    @Option(help: "Simpan negara")
    var country: String?

    @Option(help: "Simpan lintang (-90 sampai 90)")
    var latitude: String?

    @Option(help: "Simpan bujur (-180 sampai 180)")
    var longitude: String?

    @Option(help: "Simpan metode perhitungan (0-23)")
    var method: String?

    @Option(help: "Simpan mazhab (0=Syafi'i, 1=Hanafi)")
    var school: String?

    @Option(help: "Simpan zona waktu (contoh: Asia/Jakarta)")
    var timezone: String?

    @Flag(help: "Tampilkan konfigurasi saat ini")
    var show: Bool = false

    @Flag(help: "Hapus konfigurasi tersimpan")
    var clear: Bool = false

    mutating func run() throws {
        let opts = ConfigCommandOptions(
            city: city, country: country,
            latitude: latitude, longitude: longitude,
            method: method, school: school,
            timezone: timezone, show: show, clear: clear
        )
        try runConfigCommand(opts)
    }
}
