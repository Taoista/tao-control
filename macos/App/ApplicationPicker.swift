import SwiftUI

struct ApplicationPicker: View {
    let choose: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var items: [URL] = []
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack { Text("Aplicaciones del Mac").font(.title2.bold()); Spacer(); Button("Cerrar") { dismiss() } }
            TextField("Buscar aplicación",text:$search).textFieldStyle(.roundedBorder)
            List(items.filter { search.isEmpty || $0.deletingPathExtension().lastPathComponent.localizedCaseInsensitiveContains(search) },id:\.self) { url in
                Button {
                    choose(url)
                    dismiss()
                } label: {
                    HStack(spacing:10) {
                        Image(nsImage:ApplicationIcon.image(for:url)).resizable().frame(width:32,height:32)
                        Text(url.deletingPathExtension().lastPathComponent)
                        Spacer()
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }.padding(18).frame(width:410,height:460)
        .task {
            let roots = ["/Applications","/Applications/Utilities","/System/Applications","/System/Applications/Utilities",NSHomeDirectory()+"/Applications"]
            items = roots.flatMap { root in
                (try? FileManager.default.contentsOfDirectory(at:URL(fileURLWithPath:root),includingPropertiesForKeys:nil,options:.skipsHiddenFiles)) ?? []
            }.filter { url in
                let original = ApplicationIcon.originalURL(for:url)
                return original.pathExtension == "app" && Bundle(url:original)?.bundleIdentifier != nil
             }
             .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        }
    }
}
