import SwiftUI

enum DeckTheme: String, Codable, CaseIterable {
    case verde = "Verde", morado = "Morado", oscuro = "Oscuro", blanco = "Blanco"
    var scheme: ColorScheme { self == .blanco ? .light : .dark }
    var accent: Color {
        switch self {
        case .verde: return .mint
        case .morado: return Color(red:0.80,green:0.66,blue:1)
        case .oscuro: return Color(white:0.88)
        case .blanco: return Color(red:0.10,green:0.29,blue:0.53)
        }
    }
    var backdrop: [Color] {
        switch self {
        case .verde: return [Color(red:0.055,green:0.14,blue:0.16),.black]
        case .morado: return [Color(red:0.20,green:0.10,blue:0.29),Color(red:0.06,green:0.03,blue:0.10)]
        case .oscuro: return [Color(white:0.12),Color(white:0.02)]
        case .blanco: return [.white,Color(white:0.92)]
        }
    }
}
