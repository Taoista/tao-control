import Foundation

struct VideoTab: Codable {
    let key, browser, title: String
    let playing, visible, controllable: Bool
    let position, duration: Double
}
struct BrowserReport: Codable {
    var tabs: [VideoTab] = []
    var issues: [String] = []
}
enum BrowserRemote {
    static func run(_ arguments: [String]) async -> BrowserReport {
        await Task.detached(priority:.utility) {
            guard let script = Bundle.main.url(forResource:"BrowserTabs",withExtension:"js") else {
                return BrowserReport(issues:["Integración de navegador no disponible"])
            }
            let task = Process(), pipe = Pipe()
            task.executableURL = URL(fileURLWithPath:"/usr/bin/osascript")
            task.arguments = ["-l","JavaScript",script.path] + arguments
            task.standardOutput = pipe
            task.standardError = FileHandle.nullDevice
            do {
                try task.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                task.waitUntilExit()
                return try JSONDecoder().decode(BrowserReport.self,from:data)
            } catch { return BrowserReport(issues:["No se pudo consultar el navegador"]) }
        }.value
    }
}
