import Foundation
import Network

@MainActor final class DirectFader: ObservableObject {
    private var listener: NWListener?
    private var peer: NWConnection?
    private var lastPulse = Date.distantPast
    private var sequence: UInt64 = 0
    private var outstanding: FaderPacket?
    private var sent = Date.distantPast
    var session: UUID? {
        didSet { if oldValue != session { outstanding = nil; lastPulse = .distantPast } }
    }

    func start() {
        guard listener == nil else { return }
        do {
            let listener = try NWListener(using:.udp,on:48763)
            self.listener = listener
            listener.newConnectionHandler = { connection in
                Task { @MainActor in
                    connection.start(queue:.main)
                    self.receive(connection)
                }
            }
            listener.start(queue:.main)
        } catch { listener = nil }
    }

    private func receive(_ connection: NWConnection) {
        connection.receiveMessage { data,_,_,error in
            Task { @MainActor in
                guard error == nil, let data, data.count <= 512,
                      let message = try? JSONDecoder().decode(FaderPacket.self,from:data),
                      message.session == self.session else { connection.cancel(); return }
                if self.peer !== connection { self.peer?.cancel(); self.peer = connection }
                self.lastPulse = Date()
                if message.id == nil {
                    connection.send(content:data,completion:.idempotent)
                    if let pending = self.outstanding, abs(self.sent.timeIntervalSinceNow) < 2,
                       let retry = try? JSONEncoder().encode(pending) {
                        connection.send(content:retry,completion:.idempotent)
                    }
                } else if self.outstanding?.id == message.id {
                    self.outstanding = nil
                }
                self.receive(connection)
            }
        }
    }

    func send(_ request: Request) -> Bool {
        guard let peer, let session, abs(lastPulse.timeIntervalSinceNow) < 1.5 else { return false }
        sequence = max(sequence + 1,DispatchTime.now().uptimeNanoseconds)
        let packet = FaderPacket(session:session,sequence:sequence,level:request.level,id:request.id)
        guard let data = try? JSONEncoder().encode(packet) else { return false }
        outstanding = packet
        sent = Date()
        peer.send(content:data,completion:.idempotent)
        return true
    }
}
