import Foundation

final class AppState {
    static let shared = AppState()

    private let lock = NSLock()
    private(set) var sourceURL: URL?
    private(set) var running = false
    private(set) var snapshot: NodeSnapshot?

    let excludes: Set<String> = [
        "node_modules", ".pnpm-store", ".next", "dist", "build", ".cache", ".turbo", ".parcel-cache", "coverage", ".git"
    ]

    func setSource(url: URL?) {
        lock.lock(); defer { lock.unlock() }
        self.sourceURL = url
    }

    func setRunning(_ value: Bool) {
        lock.lock(); defer { lock.unlock() }
        self.running = value
    }

    func setSnapshot(_ node: NodeSnapshot?) {
        lock.lock(); defer { lock.unlock() }
        self.snapshot = node
    }

    func read<T>(_ block: (AppState) -> T) -> T {
        lock.lock(); defer { lock.unlock() }
        return block(self)
    }
}
