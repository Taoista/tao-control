import SwiftUI

enum ClockFace: String, Codable, CaseIterable {
    case classic = "Clásico", dots = "Puntos", segments = "Segmentos", flip = "Fichas"
    case rings = "Anillos", type = "Tipográfico", binary = "Binario"

    var signature: ClockInk {
        switch self {
        case .classic: return .gold
        case .dots: return .mint
        case .segments: return .coral
        case .flip: return .ice
        case .rings: return .violet
        case .type: return .gold
        case .binary: return .ice
        }
    }
}
enum ClockInk: String, Codable, CaseIterable {
    case automatic = "Del diseño", gold = "Ámbar", mint = "Menta", coral = "Coral", ice = "Celeste", violet = "Violeta"
    var color: Color {
        switch self {
        case .automatic,.gold: return Color(red:0.90,green:0.72,blue:0.45)
        case .mint: return Color(red:0.35,green:0.95,blue:0.72)
        case .coral: return Color(red:1,green:0.45,blue:0.38)
        case .ice: return Color(red:0.48,green:0.82,blue:1)
        case .violet: return Color(red:0.78,green:0.61,blue:1)
        }
    }
}

