import SwiftUI

struct PhoneChoice: Identifiable {
    let id: String
    let name: String
    let model: String

    static func discover() async throws -> [Self] {
        async let android = Task.detached { (try? AndroidBridge.devices()) ?? [] }.value
        let apple: [Self] = (try? await Task.detached {
            let file = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
            defer { try? FileManager.default.removeItem(at:file) }
            let process = Process()
            process.executableURL = URL(fileURLWithPath:"/usr/bin/xcrun")
            process.arguments = ["devicectl","list","devices","--timeout","12","--quiet","--json-output",file.path]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0,
                  let json = try JSONSerialization.jsonObject(with:Data(contentsOf:file)) as? [String:Any],
                  let result = json["result"] as? [String:Any], let devices = result["devices"] as? [[String:Any]]
            else { throw CocoaError(.fileReadUnknown) }
            return devices.compactMap { device -> Self? in
                guard let hw = device["hardwareProperties"] as? [String:Any], hw["reality"] as? String == "physical",
                      hw["deviceType"] as? String == "iPhone", let id = hw["udid"] as? String else { return nil }
                let details = device["deviceProperties"] as? [String:Any]
                return Self(id:id,name:details?["name"] as? String ?? "iPhone",model:hw["marketingName"] as? String ?? "iPhone")
            }
        }.value) ?? []
        return await apple + android
    }
}

struct DeviceSetup: View {
    @ObservedObject var host: PlayerHost
    @Environment(\.dismiss) private var dismiss
    @State private var phones: [PhoneChoice] = []
    @State private var selected = ""
    @State private var manual = false
    @State private var typed = ""
    @State private var busy = false
    @State private var note = ""
    @State private var complete = false
    private var candidate: String { manual ? typed.trimmingCharacters(in:.whitespacesAndNewlines) : selected }

    private func scan() async {
        busy = true
        defer { busy = false }
        do {
            phones = try await PhoneChoice.discover()
            selected = phones.contains { $0.id == host.device } ? host.device : phones.count == 1 ? phones[0].id : ""
            note = phones.isEmpty ? "Conecta el teléfono por USB y autoriza este Mac. Para Android instala Android SDK Platform-Tools. Después pulsa Buscar de nuevo." : ""
        } catch { note = "Comprueba que Xcode esté instalado y seleccionado en Xcode → Settings → Locations → Command Line Tools." }
    }

    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            Text(complete ? "Dispositivo configurado" : "Configurar dispositivo").font(.title.bold())
            if complete {
                Label("La app se abrió y el diseño se envió al dispositivo.",systemImage:"checkmark.circle.fill")
            } else {
                Text("Instala TAO Control en el móvil. En Android activa la depuración USB y acepta la autorización. En iPhone activa el modo de desarrollador y confía en este Mac.")
                if manual {
                    TextField("UDID del iPhone o adb:SERIE",text:$typed)
                    Text("Consulta el identificador en Xcode o con adb devices.").font(.caption)
                } else {
                    Picker("Dispositivo",selection:$selected) {
                        Text("Selecciona un dispositivo").tag("")
                        ForEach(phones) { p in Text(p.name+" · "+p.model+" · "+p.id.suffix(4)).tag(p.id) }
                    }
                }
                HStack {
                    Button("Buscar de nuevo") { Task { await scan() } }
                    Toggle("Introducir identificador",isOn:$manual)
                }
                if !note.isEmpty { Text(note).font(.callout).foregroundStyle(.secondary) }
            }
            HStack {
                if busy { ProgressView().controlSize(.small) }
                Spacer()
                Button(complete ? "Listo" : "Cerrar") { dismiss() }
                if !complete {
                    Button("Probar y sincronizar") {
                        let id = candidate
                        busy = true
                        Task {
                            defer { busy = false }
                            do { try await host.link(id); complete = true }
                            catch { note = "No se pudo abrir o sincronizar TAO Control. Revisa el cable, la autorización USB y la instalación de la app en el dispositivo." }
                        }
                    }.buttonStyle(.borderedProminent).disabled(candidate.range(of:"^([A-Fa-f0-9-]{24,40}|adb:[A-Za-z0-9._:-]+)$",options:.regularExpression) == nil)
                }
            }
        }.padding(24).frame(width:520).disabled(busy).interactiveDismissDisabled(busy).task { await scan() }
    }
}
