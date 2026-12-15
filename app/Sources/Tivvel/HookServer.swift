import Foundation
import Network
import TivvelCore

final class HookServer {
    private let tracker: SessionTracker
    private let port: UInt16
    private var listener: NWListener?
    private let maxBody = 16 * 1_024 * 1_024   // Write/Edit hooks carry whole file contents
    var onChange: ((Snapshot) -> Void)?
    init(tracker: SessionTracker, port: UInt16 = 47900) { self.tracker = tracker; self.port = port }
    func start() throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!)
        let listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] connection in connection.start(queue: .main); self?.receive(connection, data: Data()) }
        listener.stateUpdateHandler = { state in if case .failed(let error) = state { NSLog("Tivvel server: %@", "\(error)") } }
        self.listener = listener; listener.start(queue: .main)
    }
    func stop() { listener?.cancel(); listener = nil }
    func tick() { tracker.tick(); onChange?(tracker.snapshot) }
    private func receive(_ connection: NWConnection, data: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] chunk, _, complete, _ in
            guard let self else { return }; var all = data; if let chunk { all.append(chunk) }
            if all.count > self.maxBody + 16_384 { self.reply(connection, 413); return }
            if let range = all.range(of: Data("\r\n\r\n".utf8)) {
                let header = String(decoding: all[..<range.lowerBound], as: UTF8.self), body = Data(all[range.upperBound...])
                let lines = header.components(separatedBy: "\r\n"), first = lines.first?.split(separator: " ") ?? []
                let length = lines.first { $0.lowercased().hasPrefix("content-length:") }.flatMap { Int($0.split(separator: ":", maxSplits: 1)[safe: 1]?.trimmingCharacters(in: .whitespaces) ?? "") }
                guard first.count >= 2 else { self.reply(connection, 400); return }
                if body.count < (length ?? 0), !complete { self.receive(connection, data: all); return }
                let contentLength = length ?? 0   // GET requests carry no Content-Length
                guard contentLength <= self.maxBody, body.count >= contentLength else { self.reply(connection, 400); return }
                let method = String(first[0]), path = String(first[1])
                if method == "POST" && path == "/hook" {
                    let payload = body.prefix(contentLength)
                    guard (try? JSONDecoder().decode(HookEvent.self, from: payload)) != nil else { self.reply(connection, 400); return }
                    let context = SessionContext(headerLines: lines.dropFirst())
                    self.reply(connection, 200)
                    DispatchQueue.main.async { try? self.tracker.handle(json: payload, context: context); self.onChange?(self.tracker.snapshot) }
                } else if method == "GET" && path == "/status" {
                    let snapshot = self.tracker.snapshot, counts = Dictionary(uniqueKeysWithValues: snapshot.counts.map { ($0.key.rawValue, $0.value) })
                    let object: [String: Any] = ["state": snapshot.state.rawValue, "counts": counts, "project": snapshot.project as Any]
                    self.reply(connection, 200, body: (try? JSONSerialization.data(withJSONObject: object)) ?? Data("{}".utf8), contentType: "application/json")
                } else { self.reply(connection, 404) }
            } else if !complete { self.receive(connection, data: all) } else { self.reply(connection, 400) }
        }
    }
    private func reply(_ connection: NWConnection, _ status: Int, body: Data = Data(), contentType: String? = nil) {
        let reason = status == 200 ? "OK" : status == 400 ? "Bad Request" : status == 404 ? "Not Found" : "Payload Too Large"
        var header = "HTTP/1.1 \(status) \(reason)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n"; if let contentType { header += "Content-Type: \(contentType)\r\n" }; header += "\r\n"
        connection.send(content: Data(header.utf8) + body, completion: .contentProcessed { _ in connection.cancel() })
    }
}
private extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
