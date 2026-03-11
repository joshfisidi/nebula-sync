import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let state = AppState.shared
    private let indexer = Indexer()
    private var server: HTTPServer?

    private var statusItem: NSStatusItem!
    private var startStopItem: NSMenuItem!
    private var sourceItem: NSMenuItem!
    private var launchAtLoginItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()

        let token = ProcessInfo.processInfo.environment["NEBULA_SYNC_TOKEN"] ?? "nebula-dev-token"
        let server = HTTPServer(state: state, indexer: indexer, token: token)
        do {
            try server.start()
            self.server = server
        } catch {
            NSLog("Failed to start bridge server: \(error)")
        }

        updateUI()
    }

    func applicationWillTerminate(_ notification: Notification) {
        server?.stop()
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "Nebula: Idle"

        let menu = NSMenu()

        sourceItem = NSMenuItem(title: "Source: none", action: nil, keyEquivalent: "")
        sourceItem.isEnabled = false
        menu.addItem(sourceItem)

        menu.addItem(NSMenuItem.separator())

        let selectFolder = NSMenuItem(title: "Select Folder…", action: #selector(selectFolderAction), keyEquivalent: "o")
        selectFolder.target = self
        menu.addItem(selectFolder)

        startStopItem = NSMenuItem(title: "Start", action: #selector(startStopAction), keyEquivalent: "s")
        startStopItem.target = self
        menu.addItem(startStopItem)

        launchAtLoginItem = NSMenuItem(title: "Launch at Login (placeholder)", action: #selector(toggleLaunchAtLogin), keyEquivalent: "l")
        launchAtLoginItem.target = self
        launchAtLoginItem.state = .off
        menu.addItem(launchAtLoginItem)

        menu.addItem(NSMenuItem.separator())

        let quit = NSMenuItem(title: "Quit", action: #selector(quitAction), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    @objc private func selectFolderAction() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            state.setSource(url: url)
            let snapshot = indexer.buildSnapshot(from: url, excludes: state.excludes)
            state.setSnapshot(snapshot)
            updateUI()
        }
    }

    @objc private func startStopAction() {
        let currentlyRunning = state.read { $0.running }
        state.setRunning(!currentlyRunning)

        if state.read({ $0.running }), let source = state.read({ $0.sourceURL }) {
            let snapshot = indexer.buildSnapshot(from: source, excludes: state.excludes)
            state.setSnapshot(snapshot)
        }

        updateUI()
    }

    @objc private func toggleLaunchAtLogin() {
        // Placeholder toggle only. Real SMAppService integration can be added later.
        launchAtLoginItem.state = (launchAtLoginItem.state == .on) ? .off : .on
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }

    private func updateUI() {
        let info = state.read { ($0.running, $0.sourceURL?.lastPathComponent ?? "none") }
        statusItem.button?.title = info.0 ? "Nebula: Running" : "Nebula: Idle"
        startStopItem.title = info.0 ? "Stop" : "Start"
        sourceItem.title = "Source: \(info.1)"
    }
}
