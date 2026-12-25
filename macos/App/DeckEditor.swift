import SwiftUI
import UniformTypeIdentifiers

struct DeckEditor: View {
    @ObservedObject var host: PlayerHost
    @State private var draft = Deck.saved()
    @State private var slot = 0
    @State private var info = ""
    @State private var showSetup = false
    @State private var showApps = false
    @State private var dragSession = UUID()
    @State private var hover: Int?
    private var theme: DeckTheme { draft.theme ?? .verde }
    private func move(from source:Int,to target:Int) {
        guard draft.keys.indices.contains(source), draft.keys.indices.contains(target) else { return }
        let key = draft.keys.remove(at:source)
        draft.keys.insert(key,at:target)
        slot = target
        info = "Cambios sin guardar"
    }
    private func sortKeys(ascending:Bool) {
        let sorted = draft.keys.enumerated().sorted { a,b in
            let order = a.element.name.localizedStandardCompare(b.element.name)
            if order == .orderedSame { return a.offset < b.offset }
            return ascending ? order == .orderedAscending : order == .orderedDescending
        }
        slot = sorted.firstIndex { $0.offset == slot } ?? 0
        draft.keys = sorted.map(\.element)
        info = "Cambios sin guardar"
    }
    private func assign(_ url:URL) {
        guard let id = Bundle(url:ApplicationIcon.originalURL(for:url))?.bundleIdentifier else { return }
        draft.keys[slot] = DeckKey(name:url.deletingPathExtension().lastPathComponent,destination:id,symbol:"app.fill",icon:Self.icon(at:url))
        info = "Cambios sin guardar"
    }
    private func shift(_ step:Int) {
        let next = slot + step
        guard draft.keys.indices.contains(next) else { return }
        draft.keys.swapAt(slot,next)
        slot = next
    }
    private func chooseApp() {
        let picker = NSOpenPanel()
        picker.directoryURL = URL(fileURLWithPath:"/Applications")
        picker.allowedContentTypes = [.applicationBundle]
        if picker.runModal() == .OK, let url = picker.url { assign(url) }
    }
    static func icon(at url:URL) -> Data? {
        let image = ApplicationIcon.image(for:url)
        let size = NSSize(width:64,height:64)
        let thumb = NSImage(size:size)
        thumb.lockFocus()
        image.draw(in:NSRect(origin:.zero,size:size))
        thumb.unlockFocus()
        guard let tiff = thumb.tiffRepresentation else { return nil }
        return NSBitmapImageRep(data:tiff)?.representation(using:.png,properties:[:])
    }
    static func withIcons(_ input:Deck) -> Deck {
        var result = input
        for (index,key) in input.keys.enumerated() where !key.isEmpty && key.asset == nil {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier:key.destination), let updated = icon(at:url) {
                result.keys[index].icon = updated
            }
        }
        return result
    }
    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            HStack { Text("Botonera").font(.largeTitle.bold()); Spacer(); Text(host.connection).foregroundStyle(.secondary); Button("Configurar dispositivo…") { showSetup = true } }
            HStack {
                Picker("Plantilla",selection:Binding(get:{ theme },set:{ draft.theme = $0; info = "Cambios sin guardar" })) {
                    ForEach(DeckTheme.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
                Menu("Ordenar") {
                    Button("Nombre · A a Z") { sortKeys(ascending:true) }
                    Button("Nombre · Z a A") { sortKeys(ascending:false) }
                }.fixedSize()
            }
            HStack {
                Picker("Reloj del dispositivo",selection:Binding(get:{ draft.clockFace ?? .dots },set:{ draft.clockFace = $0; info = "Cambios sin guardar" })) {
                    ForEach(ClockFace.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                }
                Picker("Color",selection:Binding(get:{ draft.clockInk ?? .automatic },set:{ draft.clockInk = $0; info = "Cambios sin guardar" })) {
                    ForEach(ClockInk.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                }
            }
            HStack(spacing:24) {
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:7),count:Deck.columns),spacing:7) {
                    ForEach(0..<Deck.count,id:\.self) { i in
                        let key = draft.keys[i]
                        Button { slot = i } label: {
                            VStack {
                                if key.isEmpty { Text("Vacía").font(.caption).foregroundStyle(.secondary) }
                                else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier:key.destination) {
                                    Image(nsImage:ApplicationIcon.image(for:url)).resizable().frame(width:32,height:32)
                                } else { Image(systemName:key.symbol).font(.title2).foregroundStyle(.mint) }
                                if !key.isEmpty { Text(key.name).lineLimit(1).font(.caption) }
                            }.frame(maxWidth:.infinity,minHeight:64)
                            .background(RoundedRectangle(cornerRadius:8).fill(slot == i ? theme.accent.opacity(0.22) : Color.secondary.opacity(0.1)))
                        }.buttonStyle(.plain)
                        .overlay(RoundedRectangle(cornerRadius:8).stroke(hover == i ? theme.accent : .clear,lineWidth:2))
                        .draggable(dragSession.uuidString + ":" + String(i))
                        .dropDestination(for:String.self) { values,_ in
                            guard let item = values.first, item.hasPrefix(dragSession.uuidString + ":"), let from = Int(item.split(separator:":").last ?? ""), draft.keys.indices.contains(from) else { return false }
                            move(from:from,to:i)
                            return true
                        } isTargeted: { over in
                            if over { hover = i } else if hover == i { hover = nil }
                        }
                    }
                }
                VStack(alignment:.leading,spacing:14) {
                    Text("Tecla "+String(slot+1)).font(.headline)
                    TextField("Nombre",text:$draft.keys[slot].name).disabled(draft.keys[slot].isEmpty)
                    Button { showApps = true } label: {
                        HStack {
                            if !draft.keys[slot].isEmpty, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier:draft.keys[slot].destination) {
                                Image(nsImage:ApplicationIcon.image(for:url)).resizable().frame(width:24,height:24)
                            }
                            Text("Elegir aplicación…")
                        }
                    }
                    Button("Quitar aplicación", systemImage:"minus.circle") {
                        draft.keys[slot] = .empty
                        info = "Cambios sin guardar"
                    }.disabled(draft.keys[slot].isEmpty)
                    Menu("Otras acciones") {
                        ForEach(DeckKey.defaults.indices,id:\.self) { i in
                            Button(DeckKey.defaults[i].name) { draft.keys[slot] = DeckKey.defaults[i] }
                        }
                        Divider()
                        Button("Elegir otra aplicación…",action:chooseApp)
                    }
                    HStack {
                        Button("Anterior") { shift(-1) }.disabled(slot==0)
                        Button("Siguiente") { shift(1) }.disabled(slot==draft.keys.count-1)
                    }
                    Text("Mover tecla").font(.caption).foregroundStyle(.secondary)
                }.frame(width:190)
            }
            Divider()
            HStack {
                Text(info).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Guardar en el Mac y sincronizar") {
                    draft = Self.withIcons(draft)
                    draft.revision = UUID()
                    draft.persist()
                    host.deck = draft
                    info = "Diseño guardado"
                }.buttonStyle(.borderedProminent).disabled(draft.keys.contains { !$0.canSave })
            }
        }.padding(24).frame(minWidth:820,minHeight:420)
        .background(LinearGradient(colors:theme.backdrop,startPoint:.topLeading,endPoint:.bottomTrailing))
        .tint(theme.accent).preferredColorScheme(theme.scheme)
        .sheet(isPresented:$showApps) { ApplicationPicker(choose:assign) }
        .sheet(isPresented:$showSetup) { DeviceSetup(host:host) }
        .onAppear { draft = host.deck; showSetup = host.device.isEmpty }
    }
}
