import Foundation

enum TransportAction: String, Codable, CaseIterable {
    case back, play, pause, forward, volume, openYouTube, mute, openDiscord, openClaude, openCodex, openNotion, deckKey
}
struct Request: Codable {
    var id = UUID()
    var date = Date()
    var slot: Int?
    var revision: UUID?
    let action: TransportAction
    var level: Int?
    var target: String?
}
struct KeyReceipt: Codable {
    let id: UUID
    let error: String?
}
struct Playback: Codable {
    var hostTimeZone: String?
    var receipts: [KeyReceipt]?
    var deck: Deck?
    var date = Date()
    var title = ""
    var status = "Esperando a YouTube"
    var position = 0.0
    var duration = 0.0
    var ready = false
    var playing = false
    var acknowledged: UUID?
    var volume: Int?
    var muted: Bool?
    var faderSession: UUID?
    var faderRoundTripMS: Int?
    var volumeAck: UUID?
    var volumeFailed: Bool?
    var target: String?
    var browser: String?
    var browserNotice: String?
    var commandError: String?
}

struct FaderPacket: Codable {
    let session: UUID
    var sequence: UInt64 = 0
    var level: Int?
    var id: UUID?
}
