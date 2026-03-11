import Foundation
import Network

final class HTTPServer {
    private let state: AppState
    private let indexer: Indexer
    private let token: String
    private let port: UInt16
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "nebula.sync.http")

    init(state: AppState, indexer: Indexer, token: String, port: UInt16 = 8787) {
        self.state = state
        self.indexer = indexer
        self.token = token
        self.port = port
    }

    func start() throws {
        let params = NWParameters.tcp
        let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)

        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(connection: connection)
        }

        listener.stateUpdateHandler = { newState in
            if case .failed(let error) = newState {
                NSLog("HTTP server failed: \(error)")
            }
        }

        listener.start(queue: queue)
        self.listener = listener
        NSLog("Nebula Sync bridge listening on http://127.0.0.1:\(port)")
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self = self, let data = data, !data.isEmpty else {
                connection.cancel()
                return
            }

            let response = self.route(requestData: data)
            connection.send(content: response, completion: .contentProcessed { _ in
                connection.cancel()
            })
        }
    }

    private func route(requestData: Data) -> Data {
        guard let requestString = String(data: requestData, encoding: .utf8) else {
            return makeResponse(status: 400, body: ErrorResponse(error: "Invalid request encoding"))
        }

        let parts = requestString.components(separatedBy: "\r\n\r\n")
        let headerPart = parts.first ?? ""
        let bodyPart = parts.dropFirst().joined(separator: "\r\n\r\n")
        let headerLines = headerPart.components(separatedBy: "\r\n")
        guard let requestLine = headerLines.first else {
            return makeResponse(status: 400, body: ErrorResponse(error: "Malformed request line"))
        }

        let requestBits = requestLine.split(separator: " ")
        guard requestBits.count >= 2 else {
            return makeResponse(status: 400, body: ErrorResponse(error: "Malformed request"))
        }

        let method = String(requestBits[0])
        let rawPath = String(requestBits[1])
        let normalizedPath = URLComponents(string: "http://localhost\(rawPath)")?.path ?? rawPath

        let headers = Dictionary(uniqueKeysWithValues: headerLines.dropFirst().compactMap { line -> (String, String)? in
            let pieces = line.split(separator: ":", maxSplits: 1)
            guard pieces.count == 2 else { return nil }
            return (pieces[0].trimmingCharacters(in: .whitespaces).lowercased(),
                    pieces[1].trimmingCharacters(in: .whitespaces))
        })

        if method == "OPTIONS" {
            return makeOptionsResponse()
        }

        if method == "GET", normalizedPath == "/bridge/handshake" {
            let payload = state.read { s in
                HandshakeResponse(
                    ok: true,
                    bridge: "nebula-sync",
                    token: token,
                    sourcePath: s.sourceURL?.path,
                    endpoints: BridgeEndpoints(
                        health: "/health",
                        sourceCurrent: "/source/current",
                        sourceSelect: "/source/select",
                        sourceList: "/source/list",
                        graphSnapshot: "/graph/snapshot"
                    )
                )
            }
            return makeResponse(status: 200, body: payload)
        }

        guard headers["authorization"] == "Bearer \(token)" else {
            return makeResponse(status: 401, body: ErrorResponse(error: "Unauthorized"))
        }

        switch (method, normalizedPath) {
        case ("GET", "/health"):
            let current = state.read { s in
                HealthResponse(ok: true, running: s.running, sourcePath: s.sourceURL?.path, timestamp: ISO8601DateFormatter().string(from: Date()))
            }
            return makeResponse(status: 200, body: current)

        case ("GET", "/source/current"):
            let source = state.read { s in SourceResponse(sourcePath: s.sourceURL?.path) }
            return makeResponse(status: 200, body: source)

        case ("GET", "/source/list"):
            let basePath = sourceListBasePath(from: rawPath, fallback: state.read { $0.sourceURL?.path ?? NSHomeDirectory() })
            let list = listFolders(basePath: basePath)
            return makeResponse(status: 200, body: list)

        case ("POST", "/source/select"):
            guard let bodyData = bodyPart.data(using: .utf8),
                  let request = try? JSONDecoder().decode(SelectSourceRequest.self, from: bodyData) else {
                return makeResponse(status: 400, body: ErrorResponse(error: "Invalid JSON body"))
            }
            let url = URL(fileURLWithPath: request.path)
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
                return makeResponse(status: 400, body: ErrorResponse(error: "Path must be an existing directory"))
            }

            state.setSource(url: url)
            let snapshot = indexer.buildSnapshot(from: url, excludes: state.excludes)
            state.setSnapshot(snapshot)
            return makeResponse(status: 200, body: SourceResponse(sourcePath: url.path))

        case ("GET", "/graph/snapshot"):
            let maybeSnapshot = state.read { $0.snapshot }
            if let snap = maybeSnapshot {
                return makeResponse(status: 200, body: snap)
            }
            return makeResponse(status: 404, body: ErrorResponse(error: "No snapshot yet. Select a source first."))

        default:
            return makeResponse(status: 404, body: ErrorResponse(error: "Not found"))
        }
    }

    private func sourceListBasePath(from rawPath: String, fallback: String) -> String {
        guard let components = URLComponents(string: "http://localhost\(rawPath)"),
              let base = components.queryItems?.first(where: { $0.name == "root" })?.value,
              !base.isEmpty else {
            return fallback
        }
        return base
    }

    private func listFolders(basePath: String) -> SourceListResponse {
        let url = URL(fileURLWithPath: basePath)
        let fm = FileManager.default
        let entries = (try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []

        let folders = entries.compactMap { item -> SourceFolder? in
            let values = try? item.resourceValues(forKeys: [.isDirectoryKey])
            guard values?.isDirectory == true else { return nil }
            return SourceFolder(name: item.lastPathComponent, path: item.path)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }

        return SourceListResponse(base: basePath, folders: folders)
    }

    private func makeOptionsResponse() -> Data {
        var response = "HTTP/1.1 204 No Content\r\n"
        response += "Access-Control-Allow-Origin: *\r\n"
        response += "Access-Control-Allow-Methods: GET,POST,OPTIONS\r\n"
        response += "Access-Control-Allow-Headers: Authorization,Content-Type\r\n"
        response += "Connection: close\r\n\r\n"
        return Data(response.utf8)
    }

    private func makeResponse<T: Encodable>(status: Int, body: T) -> Data {
        let statusText: String = switch status {
        case 200: "OK"
        case 204: "No Content"
        case 400: "Bad Request"
        case 401: "Unauthorized"
        case 404: "Not Found"
        default: "Internal Server Error"
        }

        let jsonData = (try? JSONEncoder().encode(body)) ?? Data("{}".utf8)
        var response = "HTTP/1.1 \(status) \(statusText)\r\n"
        response += "Content-Type: application/json\r\n"
        response += "Content-Length: \(jsonData.count)\r\n"
        response += "Access-Control-Allow-Origin: *\r\n"
        response += "Access-Control-Allow-Methods: GET,POST,OPTIONS\r\n"
        response += "Access-Control-Allow-Headers: Authorization,Content-Type\r\n"
        response += "Connection: close\r\n\r\n"

        return Data(response.utf8) + jsonData
    }
}
