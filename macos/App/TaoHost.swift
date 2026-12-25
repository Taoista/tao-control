import SwiftUI

@main struct TaoHost: App {
    @StateObject private var host: PlayerHost
    init() {
        let service = PlayerHost()
        _host = StateObject(wrappedValue:service)
        Task { await service.run() }
    }
    var body: some Scene {
        Window("TAO Control · Administrador", id:"editor") {
            DeckEditor(host:host)
        }
    }
}

@MainActor final class PlayerHost: ObservableObject {
    @Published var connection = "Esperando al mando"
    @Published var deck = DeckEditor.withIcons(Deck.saved())
    @Published private(set) var device = UserDefaults.standard.string(forKey:"device") ?? UserDefaults.standard.string(forKey:"linkedIPhone") ?? ""
    func link(_ id:String) async throws {
        let bridge = Bridge(device:id)
        var sample = Playback()
        sample.deck = deck
        sample.hostTimeZone = TimeZone.autoupdatingCurrent.identifier
        try await bridge.testApp()
        _ = try await bridge.exchange(sample)
        UserDefaults.standard.set(id,forKey:"linkedIPhone")
        device = id
        connection = id.hasPrefix("adb:") ? "Android conectado" : "iPhone conectado"
    }
    private var running = false
    private var acknowledged: UUID?
    private var receipts: [KeyReceipt] = UserDefaults.standard.data(forKey:"keyReceipts")
        .flatMap { try? JSONDecoder().decode([KeyReceipt].self,from:$0) } ?? []
    private var commandError: String?

    private func execute(_ request:Request) async -> String? {
        let key: DeckKey
        switch request.action {
        case .deckKey:
            guard let slot = request.slot, deck.keys.indices.contains(slot), request.revision == deck.revision else { return "El diseño ha cambiado" }
            key = deck.keys[slot]
        case .volume:
            guard let value = request.level, OutputVolume.set(value) else { return "Volumen no disponible" }
            return nil
        case .mute, .openYouTube, .openClaude, .openCodex, .openDiscord, .openNotion:
            let legacy: [TransportAction:Int] = [.openYouTube:0,.openDiscord:1,.openClaude:2,.openCodex:3,.openNotion:4,.mute:5]
            guard let index = legacy[request.action] else { return "Acción no disponible" }
            key = DeckKey.defaults[index]
        default: return "Control de reproducción retirado"
        }
        guard !key.isEmpty else { return "Tecla vacía" }
        switch key.destination {
        case "youtube":
            return NSWorkspace.shared.open(URL(string:"https://www.youtube.com/")!) ? nil : "No se pudo abrir YouTube"
        case "mute":
            guard let value = request.level, [0,1].contains(value), OutputVolume.setMuted(value==1) else { return "Silencio no disponible" }
            return nil
        default:
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier:key.destination) else { return "Aplicación no instalada" }
            do { _ = try await NSWorkspace.shared.openApplication(at:url,configuration:.init()); return nil }
            catch { return "No se pudo abrir "+key.name }
        }
    }

    private var direct = DirectFader()
    private var fileUpdate = Date.distantPast
    private var volumeAck: UUID?
    private var volumeFailed = false

    private func followVolume(_ id:String) async {
        let bridge = Bridge(device:id)
        while !Task.isCancelled && device == id {
            do {
                if let request = try await bridge.latestVolume(), request.id != volumeAck,
                   request.action == .volume, let level = request.level, abs(request.date.timeIntervalSinceNow) < 3 {
                    guard request.date > direct.updated else { try? await Task.sleep(for:.milliseconds(80)); continue }
                    fileUpdate = Date()
                    volumeFailed = !OutputVolume.set(level)
                    volumeAck = request.id
                }
            } catch {
                try? await Task.sleep(for: .milliseconds(350))
            }
            try? await Task.sleep(for: .milliseconds(55))
        }
    }

    func run() async {
        guard !running else { return }
        running = true
        defer { running = false }
        while !Task.isCancelled {
            if device.isEmpty && UserDefaults.standard.string(forKey:"simulator") == nil {
                connection = "Configura tu dispositivo"
                try? await Task.sleep(for:.milliseconds(400))
            } else { await runSession(device) }
        }
    }

    private func runSession(_ id:String) async {
        direct = DirectFader()
        fileUpdate = .distantPast
        volumeAck = nil
        let fader = direct
        let volume = Task { await followVolume(id) }
        let stream = Task { if !id.hasPrefix("adb:") { await fader.run(device:id) } }
        let bridge = Bridge(device:id)
        defer { volume.cancel(); stream.cancel() }
        while !Task.isCancelled && device == id {
            var state = Playback()
            state.deck = deck
            state.volume = OutputVolume.level()
            state.muted = OutputVolume.muted()
            state.faderSession = direct.session
            state.faderRoundTripMS = direct.roundTripMS
            state.volumeAck = direct.updated > fileUpdate ? direct.ack : volumeAck
            state.volumeFailed = direct.updated > fileUpdate ? direct.failed : volumeFailed
            state.commandError = commandError
            state.hostTimeZone = TimeZone.autoupdatingCurrent.identifier
            state.date = Date()
            state.acknowledged = acknowledged
            state.receipts = receipts
            do {
                let requests = try await bridge.exchange(state)
                guard device == id else { return }
                connection = id.hasPrefix("adb:") ? "Android conectado" : "iPhone conectado"
                for request in requests where !receipts.contains(where: { $0.id == request.id }) && abs(request.date.timeIntervalSinceNow) < 15 {
                    commandError = await execute(request)
                    acknowledged = request.id
                    receipts.append(KeyReceipt(id:request.id,error:commandError))
                    receipts = Array(receipts.suffix(128))
                    if let data = try? JSONEncoder().encode(receipts) { UserDefaults.standard.set(data,forKey:"keyReceipts") }
                }
            } catch { connection = "Esperando al mando" }
            try? await Task.sleep(for:.milliseconds(650))
        }
    }
}

actor Bridge {
    private let simulator = UserDefaults.standard.string(forKey:"simulator")
    private var cachedDocuments: URL?

    private func documents(for simulator: String) throws -> URL {
        if let cachedDocuments, FileManager.default.fileExists(atPath:cachedDocuments.path) { return cachedDocuments }
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath:"/usr/bin/xcrun")
        process.arguments = ["simctl","get_app_container",simulator,"cl.taoista.taocontrol.poc","data"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0, let path = String(data:data,encoding:.utf8) else { throw CocoaError(.fileReadUnknown) }
        let url = URL(fileURLWithPath:path.trimmingCharacters(in:.whitespacesAndNewlines)).appending(path:"Documents")
        cachedDocuments = url
        return url
    }
    private let device: String
    private let folder = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
    init(device:String) { self.device = device; try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true) }
    deinit { try? FileManager.default.removeItem(at:folder) }

    private var adbTarget: [String]? {
        device.hasPrefix("adb:") ? ["-s", String(device.dropFirst(4))] : nil
    }

    func testApp() throws {
        if let target = adbTarget {
            _ = try AndroidBridge.run(target + ["shell", "am", "start", "-W", "-n", AndroidBridge.package + "/.MainActivity"])
            return
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath:"/usr/bin/xcrun")
        process.arguments = ["devicectl","device","process","launch","--quiet","--timeout","15","--device",device,"cl.taoista.taocontrol.poc"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        if process.terminationStatus != 0 { throw CocoaError(.executableNotLoadable) }
    }

    func latestVolume() throws -> Request? {
        if let target = adbTarget {
            let data = try AndroidBridge.run(target + ["exec-out", "run-as", AndroidBridge.package, "cat", "files/volume.json"])
            return try? JSONDecoder().decode(Request.self, from: data)
        }
        let destination = try simulator.map { try documents(for:$0) } ?? folder
        let file = destination.appending(path:"volume.json")
        if simulator == nil {
            guard !device.isEmpty else { throw CocoaError(.fileNoSuchFile) }
            try copy("from","Documents/volume.json",file.path)
        }
        guard let data = try? Data(contentsOf:file) else { return nil }
        return try JSONDecoder().decode(Request.self,from:data)
    }

    func exchange(_ state: Playback) throws -> [Request] {
        if let target = adbTarget {
            let snapshot = folder.appending(path: "playback.json")
            try JSONEncoder().encode(state).write(to: snapshot, options: .atomic)
            let write = "run-as " + AndroidBridge.package + " sh -c 'mkdir -p files && cat > files/playback.tmp && mv files/playback.tmp files/playback.json'"
            _ = try AndroidBridge.run(target + ["shell", "-T", write], input: snapshot)
            let data = try AndroidBridge.run(target + ["exec-out", "run-as", AndroidBridge.package, "cat", "files/transport.json"])
            return (try? JSONDecoder().decode([Request].self, from: data)) ?? []
        }
        let destination = try simulator.map { try documents(for:$0) } ?? folder
        let snapshot = destination.appending(path:"playback.json")
        let command = destination.appending(path:"transport.json")
        try JSONEncoder().encode(state).write(to:snapshot,options:.atomic)
        if simulator == nil {
            guard !device.isEmpty else { throw CocoaError(.fileNoSuchFile) }
            try copy("to",snapshot.path,"Documents/playback.json")
            do { try copy("from","Documents/transport.json",command.path) }
            catch { return [] }
        }
        guard let data = try? Data(contentsOf:command) else { return [] }
        if let batch = try? JSONDecoder().decode([Request].self,from:data) { return batch }
        return [try JSONDecoder().decode(Request.self,from:data)]
    }

    private func copy(_ direction:String,_ source:String,_ destination:String) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath:"/usr/bin/xcrun")
        process.arguments = ["devicectl","device","copy",direction,"--quiet","--timeout","5","--device",device,"--domain-type","appDataContainer","--domain-identifier","cl.taoista.taocontrol.poc","--source",source,"--destination",destination]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        if process.terminationStatus != 0 { throw CocoaError(.fileReadUnknown) }
    }
}
