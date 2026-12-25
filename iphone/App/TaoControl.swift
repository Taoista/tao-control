import SwiftUI

@main struct TaoControl: App {
    var body: some Scene { WindowGroup { Dashboard() } }
}

struct Dashboard: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var direct = DirectFader()
    @State private var volumeRequest: Request?
    @State private var state = Playback()
    @State private var online = false
    @State private var pending: [Request] = []
    @State private var error = ""
    private var theme: DeckTheme { deck.theme ?? .verde }
    private var cyan: Color { theme.accent }
    @State private var hostStamp: Date?
    @State private var receiptUptime: TimeInterval = 0
    private var macNow: Date? {
        hostStamp.map { $0.addingTimeInterval(ProcessInfo.processInfo.systemUptime - receiptUptime) }
    }
    @State private var page = 1
    @State private var deck = Deck.saved()
    func press(_ slot: Int) {
        guard online, !deck.keys[slot].isEmpty else { return }
        guard pending.count < 64 else { error = "Cola llena. Espera la confirmación del Mac"; return }
        let mute = deck.keys[slot].destination == "mute"
        let lastMute = pending.last { $0.level != nil }?.level.map { $0 == 1 } ?? state.muted ?? false
        let request = Request(date:macNow ?? Date(),slot:slot, revision:deck.revision, action:.deckKey, level:mute ? (lastMute ? 0 : 1) : nil)
        do {
            let batch = pending + [request]
            try JSONEncoder().encode(batch).write(to: URL.documentsDirectory.appending(path: "transport.json"), options: .atomic)
            pending = batch
            error = ""
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } catch { self.error = error.localizedDescription }
    }

    func setVolume(_ value: Int) {
        guard online, state.volume != nil, (volumeRequest?.level ?? state.volume) != value else { return }
        let request = Request(date:macNow ?? Date(),action: .volume, level: value)
        do {
            if !direct.send(request) {
                try JSONEncoder().encode(request).write(to: URL.documentsDirectory.appending(path:"volume.json"), options:.atomic)
            }
            volumeRequest = request
            error = ""
        } catch { self.error = error.localizedDescription }
    }

    var body: some View {
        ZStack(alignment:.bottom) {
            Group {
            if page == 0 { CalendarPage() }
            else if page == 2 { ClockPage(stamp:hostStamp,received:receiptUptime,zone:state.hostTimeZone.flatMap(TimeZone.init(identifier:)),connected:online,face:deck.clockFace ?? .dots,ink:deck.clockInk ?? .automatic) }
            else { HStack(spacing:6) {
                GeometryReader { geo in
                    let side = max(1,min((geo.size.width-40)/CGFloat(Deck.columns),(geo.size.height-16)/3))
                    VStack(spacing:8) {
                        ForEach(0..<3) { row in
                            HStack(spacing:8) {
                                ForEach(0..<Deck.columns,id:\.self) { col in tile(row*Deck.columns+col,side) }
                            }
                        }
                    }.frame(maxWidth:.infinity,maxHeight:.infinity)
                }
                Divider()
                VStack {
                    VolumeFader(level:online ? volumeRequest?.level ?? state.volume : nil,change:setVolume)
                    if !online { Label("Sin conexión",systemImage:"bolt.slash").font(.caption2) }
                    if !error.isEmpty { Text(error).font(.caption2).foregroundStyle(.orange) }
                }.frame(width:68)
            }.padding(.leading,7).padding(.trailing,2).padding(.vertical,4) }
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
                .contentShape(Rectangle())
                .simultaneousGesture(DragGesture(minimumDistance:24).onEnded { value in
                    let x = value.translation.width
                    if abs(x) > 40 && abs(x) > abs(value.translation.height)*1.4 {
                        withAnimation(.easeOut(duration:0.16)) { page = max(0,min(2,page + (x < 0 ? 1 : -1))) }
                    }
                })
        }
        .accessibilityScrollAction { edge in
            if edge == .leading { page = min(2,page+1) }
            if edge == .trailing { page = max(0,page-1) }
        }
        .background(RadialGradient(colors:theme.backdrop,center:.leading,startRadius:4,endRadius:650).ignoresSafeArea())
        .preferredColorScheme(theme.scheme)
        .tint(cyan)
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = phase == .active
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task {
            if let data = try? Data(contentsOf:URL.documentsDirectory.appending(path:"transport.json")),
               let saved = try? JSONDecoder().decode([Request].self,from:data) {
                pending = saved.filter { abs($0.date.timeIntervalSinceNow) < 15 }
            }
            var previousStamp: Date?
            direct.start()
            while !Task.isCancelled {
                if let data = try? Data(contentsOf: URL.documentsDirectory.appending(path:"playback.json")),
                   let next = try? JSONDecoder().decode(Playback.self,from:data) {
                    if let sent = volumeRequest {
                        if next.volumeAck == sent.id {
                            volumeRequest = nil
                            if next.volumeFailed == true { error = "El Mac no pudo ajustar el volumen" }
                        } else if (macNow?.timeIntervalSince(sent.date) ?? 0) > 4 {
                            volumeRequest = nil
                            error = "Volumen sin confirmar"
                        }
                    }
                    direct.session = next.faderSession
                    if let board = next.deck, board.keys.count == Deck.count, board != deck { deck = board; board.persist() }
                    state = next
                    if let previousStamp, previousStamp != next.date {
                        hostStamp = next.date
                        receiptUptime = ProcessInfo.processInfo.systemUptime
                    }
                    previousStamp = next.date
                    online = hostStamp != nil && ProcessInfo.processInfo.systemUptime - receiptUptime < 8
                    if let receipts = next.receipts, !pending.isEmpty {
                        let ids = Set(pending.map(\.id))
                        let received = receipts.filter { ids.contains($0.id) }
                        if let failure = received.compactMap(\.error).last { error = failure }
                        let done = Set(received.map(\.id))
                        pending.removeAll { done.contains($0.id) }
                    }
                }
                if pending.contains(where: { (macNow?.timeIntervalSince($0.date) ?? 0) > 20 }) {
                    pending.removeAll { (macNow?.timeIntervalSince($0.date) ?? 0) > 20 }
                    error = "El Mac no confirmó una de las pulsaciones"
                }
                try? await Task.sleep(for:.milliseconds(400))
            }
        }
    }

    @ViewBuilder func tile(_ slot: Int, _ side: CGFloat) -> some View {
        let key = deck.keys[slot]
        let muted = key.destination == "mute" && state.muted == true
        let title = muted ? "Activar audio" : key.name
        if key.isEmpty {
            RoundedRectangle(cornerRadius:13).strokeBorder(Color.primary.opacity(0.10))
                .frame(width:side,height:side).allowsHitTesting(false).accessibilityHidden(true)
        } else {
        Button { press(slot) } label: {
            VStack(spacing:3) {
                Group {
                    if key.destination == "youtube" {
                        ZStack {
                            RoundedRectangle(cornerRadius:side*0.08).fill(.red).aspectRatio(1.42,contentMode:.fit)
                            Image(systemName:"play.fill").foregroundStyle(.white).font(.system(size:side*0.17))
                        }
                    } else if let asset = key.asset {
                        Image(asset).resizable().scaledToFit()
                    } else if let data = key.icon, let icon = UIImage(data:data) {
                        Image(uiImage:icon).resizable().scaledToFit()
                    } else {
                        Image(systemName:key.destination == "mute" && !muted ? "speaker.wave.2.fill" : key.symbol)
                            .font(.system(size:side*0.30)).foregroundStyle(muted ? Color.orange : cyan)
                    }
                }.frame(width:side*0.50,height:side*0.50)
                Text(title).font(.caption.bold()).minimumScaleFactor(0.7).lineLimit(1)
            }.frame(width:side,height:side)
                .background(RoundedRectangle(cornerRadius:13).fill(Color.primary.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius:13).stroke(muted ? .orange : cyan.opacity(0.3)))
        }.buttonStyle(.plain).accessibilityLabel(title).accessibilityIdentifier("deckKey-"+String(slot))
            .disabled(!online || (key.destination == "mute" && state.muted == nil))
        }
    }
}
