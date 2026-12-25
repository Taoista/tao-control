import Foundation

struct DeckKey: Codable, Equatable {
    var name: String
    var destination: String
    var symbol: String
    var asset: String?
    var icon: Data?

    static let empty = DeckKey(name:"", destination:"", symbol:"")
    var isEmpty: Bool { destination.isEmpty }
    var canSave: Bool { isEmpty || !name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }

    static let defaults = [
        DeckKey(name:"YouTube", destination:"youtube",symbol:"play.rectangle.fill"),
        DeckKey(name:"Discord", destination:"com.hnc.Discord",symbol:"message.fill",asset:"logoDiscord"),
        DeckKey(name:"Claude", destination:"com.anthropic.claudefordesktop",symbol:"sparkles",asset:"logoClaude"),
        DeckKey(name:"Codex", destination:"com.openai.codex",symbol:"terminal",asset:"logoCodex"),
        DeckKey(name:"Notion", destination:"notion.id",symbol:"book",asset:"logoNotion"),
        DeckKey(name:"Silenciar", destination:"mute",symbol:"speaker.slash.fill"),
        DeckKey(name:"Finder", destination:"com.apple.finder",symbol:"folder.fill"),
        DeckKey(name:"Safari", destination:"com.apple.Safari",symbol:"safari.fill"),
        DeckKey(name:"Terminal", destination:"com.apple.Terminal",symbol:"apple.terminal"),
        DeckKey(name:"Notas", destination:"com.apple.Notes",symbol:"note.text"),
        DeckKey(name:"Calendario", destination:"com.apple.iCal",symbol:"calendar"),
        DeckKey(name:"VS Code", destination:"com.microsoft.VSCode",symbol:"chevron.left.forwardslash.chevron.right"),
        DeckKey(name:"Recordatorios", destination:"com.apple.reminders",symbol:"checklist"),
        DeckKey(name:"Calculadora", destination:"com.apple.calculator",symbol:"plus.forwardslash.minus"),
        DeckKey(name:"Vista Previa", destination:"com.apple.Preview",symbol:"photo"),
        DeckKey(name:"Mail", destination:"com.apple.mail",symbol:"envelope"),
        DeckKey(name:"Mapas", destination:"com.apple.Maps",symbol:"map"),
        DeckKey(name:"Fotos", destination:"com.apple.Photos",symbol:"photo.stack")
    ]
}

struct Deck: Codable, Equatable {
    var revision = UUID()
    var theme: DeckTheme?
    var clockFace: ClockFace?
    var clockInk: ClockInk?
    static let columns = 6
    static let rows = 3
    static let count = columns * rows
    static func expanded(_ old: [DeckKey]) -> [DeckKey] {
        guard old.count == 12 || old.count == 15 else { return old }
        let width = old.count/rows
        return (0..<rows).flatMap { row -> [DeckKey] in
            var keys = Array(old[row*width..<(row+1)*width])
            if width == 4 { keys.append(DeckKey.defaults[12+row]) }
            keys.append(DeckKey.defaults[15+row])
            return keys
        }
    }
    var keys = expanded(Array(DeckKey.defaults.prefix(12)))
    static let original = Deck(revision:UUID(uuidString:"00000000-0000-0000-0000-000000000003")!)
    static func saved() -> Deck {
        guard let data = UserDefaults.standard.data(forKey:"savedDeck"),
              var deck = try? JSONDecoder().decode(Deck.self,from:data) else { return original }
        if deck.keys.count == 12 || deck.keys.count == 15 {
            deck.keys = expanded(deck.keys)
            deck.revision = UUID()
            deck.persist()
        }
        guard deck.keys.count == count else { return original }
        return deck
    }
    func persist() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data,forKey:"savedDeck") }
    }
}
