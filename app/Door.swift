// Door.swift: the small HTTP server on loopback (from Mantra Workflow's Door.swift; v80 adds files and the Host / Origin check).
// What each address does: Api.answer.
import Foundation
import Network

struct Answer {
    var code = 200, body = Data(), type = "application/json"
    init(_ code: Int, _ json: [String: Any]) {
        self.code = code; body = (try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])) ?? Data("{}".utf8)
    }
    init(file: Data, type: String) { body = file; self.type = type }
}

final class Door {
    private var listener: NWListener?
    private let q = DispatchQueue(label: "voice.door", attributes: .concurrent)

    private let port: UInt16, route: (Request) -> Answer
    init(port: UInt16, route: @escaping (Request) -> Answer) { self.port = port; self.route = route }

    func start() {
        let params = NWParameters.tcp
        params.requiredInterfaceType = .loopback
        params.allowLocalEndpointReuse = true
        do {
            let l = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
            l.newConnectionHandler = { [weak self] c in self?.accept(c) }
            l.stateUpdateHandler = { [port] s in
                if case .failed(let e) = s { NSLog("[Door] %@", "API failed on :\(port): \(e)") }
                if case .ready = s { NSLog("[Door] %@", "API listening on 127.0.0.1:\(port)") }
            }
            l.start(queue: q)
            listener = l
        } catch { NSLog("[Door] %@", "API could not start: \(error)") }
    }

    private final class Conn {
        let c: NWConnection
        var buf = Data()
        init(_ c: NWConnection) { self.c = c }
    }

    private func accept(_ c: NWConnection) {
        let conn = Conn(c)
        c.start(queue: q)
        read(conn)
    }

    private func read(_ conn: Conn) {
        conn.c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, done, err in
            guard let self else { return }
            if let data { conn.buf.append(data) }
            if let req = Request.parse(conn.buf) {
                DispatchQueue.global(qos: .userInitiated).async {
                    self.reply(conn.c, self.route(req))
                }
                return
            }
            if done || err != nil || conn.buf.count > (4 << 20) { conn.c.cancel(); return }
            self.read(conn)
        }
    }

    private func reply(_ c: NWConnection, _ a: Answer) {
        let code = a.code, body = a.body
        let word = [200: "OK", 403: "Forbidden", 404: "Not Found", 409: "Conflict"][code] ?? "Bad Request"
        let head = "HTTP/1.1 \(code) \(word)\r\nContent-Type: \(a.type)\r\nCache-Control: no-store\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        var out = Data(head.utf8); out.append(body)
        c.send(content: out, completion: .contentProcessed { _ in c.cancel() })
    }

    struct Request {
        let method: String
        let path: String
        let json: [String: Any]
        var origin = "", host = ""         // a browser names both: only our own page may come in

        static func parse(_ d: Data) -> Request? {
            guard let end = d.range(of: Data("\r\n\r\n".utf8)) else { return nil }
            let head = String(decoding: d[d.startIndex..<end.lowerBound], as: UTF8.self)
            let lines = head.components(separatedBy: "\r\n")
            let first = (lines.first ?? "").split(separator: " ").map(String.init)
            guard first.count >= 2 else { return Request(method: "", path: "", json: [:]) }
            var length = 0, origin = "", host = ""
            for l in lines.dropFirst() {
                let p = l.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                if p.count == 2, p[0].lowercased() == "content-length" { length = max(0, Int(p[1]) ?? 0) }
                if p.count == 2, p[0].lowercased() == "origin" { origin = p[1] }
                if p.count == 2, p[0].lowercased() == "host" { host = p[1] }
            }
            let body = d[end.upperBound...]
            if body.count < length { return nil }
            let j = (try? JSONSerialization.jsonObject(with: Data(body.prefix(length)))) as? [String: Any] ?? [:]
            return Request(method: first[0], path: String(first[1].split(separator: "?").first ?? ""), json: j, origin: origin, host: host)
        }
    }
}
