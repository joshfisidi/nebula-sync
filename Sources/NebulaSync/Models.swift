import Foundation

struct NodeSnapshot: Codable {
    let name: String
    let path: String
    let isDirectory: Bool
    let children: [NodeSnapshot]
}

struct HealthResponse: Codable {
    let ok: Bool
    let running: Bool
    let sourcePath: String?
    let timestamp: String
}

struct SourceResponse: Codable {
    let sourcePath: String?
}

struct SourceListResponse: Codable {
    let base: String
    let folders: [SourceFolder]
}

struct SourceFolder: Codable {
    let name: String
    let path: String
}

struct HandshakeResponse: Codable {
    let ok: Bool
    let bridge: String
    let token: String
    let sourcePath: String?
    let endpoints: BridgeEndpoints
}

struct BridgeEndpoints: Codable {
    let health: String
    let sourceCurrent: String
    let sourceSelect: String
    let sourceList: String
    let graphSnapshot: String
}

struct SelectSourceRequest: Codable {
    let path: String
}

struct ErrorResponse: Codable {
    let error: String
}
