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

struct SelectSourceRequest: Codable {
    let path: String
}

struct ErrorResponse: Codable {
    let error: String
}
