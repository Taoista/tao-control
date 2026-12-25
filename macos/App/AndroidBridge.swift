import Foundation

enum AndroidBridge {
    static let package = "cl.taoista.taocontrol.android"
    static func run(_ arguments: [String], input: URL? = nil) throws -> Data {
        let env = ProcessInfo.processInfo.environment
        let locations = [env["ANDROID_HOME"], env["ANDROID_SDK_ROOT"],
                         NSHomeDirectory() + "/Library/Android/sdk"].compactMap { $0 }.map { $0 + "/platform-tools/adb" }
        guard let adb = (locations + ["/opt/homebrew/bin/adb", "/usr/local/bin/adb"]).first(where: FileManager.default.isExecutableFile) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: adb)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let source = try input.map { try FileHandle(forReadingFrom: $0) }
        defer { try? source?.close() }
        process.standardInput = source ?? FileHandle.nullDevice
        try process.run()
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 10, execute: timeout)
        defer { timeout.cancel() }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw CocoaError(.fileReadUnknown) }
        return data
    }

    static func devices() throws -> [PhoneChoice] {
        let list = String(decoding: try run(["devices", "-l"]), as: UTF8.self)
        return list.split(whereSeparator: \.isNewline).compactMap { line in
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count >= 2, fields[1] == "device" else { return nil }
            let model = fields.first { $0.hasPrefix("model:") }?.dropFirst(6).replacingOccurrences(of: "_", with: " ")
            return PhoneChoice(id: "adb:" + fields[0], name: model ?? String(fields[0]), model: "Android")
        }
    }
}
