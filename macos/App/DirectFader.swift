import Foundation
import Network

@MainActor final class DirectFader {
    let session = UUID()
    private var connection: NWConnection?
    private var lastSequence: UInt64 = 0
    private(set) var ack: UUID?
    private(set) var failed = false
    private(set) var updated = Date.distantPast
    private(set) var roundTripMS: Int?
    private var probe = Date()
    private var nonce: UInt64 = 0

    func run(device: String) async {
        guard !device.isEmpty else { return }
        while !Task.isCancelled {
            let link = NWConnection(host:NWEndpoint.Host(device + ".coredevice.local"),port:48763,using:.udp)
            connection = link
            link.start(queue:.main)
            receive(link)
            while !Task.isCancelled, connection === link {
                nonce &+= 1
                probe = Date()
                send(FaderPacket(session:session,sequence:nonce),via:link)
                try? await Task.sleep(for:.milliseconds(350))
            }
            link.cancel()
            try? await Task.sleep(for:.milliseconds(250))
        }
    }

    private func send(_ packet: FaderPacket, via link: NWConnection) {
        if let data = try? JSONEncoder().encode(packet) { link.send(content:data,completion:.idempotent) }
    }

    private func receive(_ link: NWConnection) {
        link.receiveMessage { data,_,_,error in
            Task { @MainActor in
                guard self.connection === link else { return }
                guard error == nil else { self.connection = nil; self.roundTripMS = nil; return }
                if let data, data.count <= 512, let packet = try? JSONDecoder().decode(FaderPacket.self,from:data), packet.session == self.session {
                    if let id = packet.id, let level = packet.level, packet.sequence > self.lastSequence {
                        self.lastSequence = packet.sequence
                        self.failed = !OutputVolume.set(level)
                        self.updated = Date()
                        self.ack = id
                        self.send(packet,via:link)
                    } else if let id = packet.id, id == self.ack {
                        self.send(packet,via:link)
                    } else if packet.id == nil, packet.sequence == self.nonce {
                        self.roundTripMS = Int(-self.probe.timeIntervalSinceNow * 1000)
                    }
                }
                self.receive(link)
            }
        }
    }
}
