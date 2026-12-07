import AppKit
import Carbon
import CoreGraphics
import Network

enum Context: String, CaseIterable {
    case contextReady = "context-ready"
    case excluded, office, powerpoint
    case ctrlGApp = "ctrl-g-app"
    case finder, slack, macskk
}

let vicinaeApps = ["com.vicinaehq.Vicinae", "com.vicinae.Vicinae"]
let appContexts: [String: Set<Context>] = {
    var contexts: [String: Set<Context>] = [
        "com.github.wez.wezterm": [.excluded],
        "org.gnu.Emacs": [.excluded],
        "com.apple.Terminal": [.excluded],
        "com.microsoft.Excel": [.office],
        "com.microsoft.Powerpoint": [.office, .powerpoint],
        "com.microsoft.Word": [.office],
        "com.tinyspeck.slackmacgap": [.ctrlGApp, .slack],
        "com.vivaldi.Vivaldi": [.ctrlGApp],
        "com.apple.finder": [.finder],
    ]
    for app in vicinaeApps { contexts[app] = [.ctrlGApp] }
    return contexts
}()
let macSKKSourceIDs = Set(["ascii", "hiragana", "katakana", "hankaku", "eisu"].map {
    "net.mtgto.inputmethod.macSKK." + $0
})

func firstVicinaePanelBundleID(in windows: [[String: Any]], bundleIDByPID: [pid_t: String]) -> String? {
    let panelLevel = CGWindowLevelForKey(.statusWindow)
    for window in windows {
        guard let owner = window[kCGWindowOwnerPID as String] as? pid_t,
              let bundleID = bundleIDByPID[owner],
              window[kCGWindowLayer as String] as? Int32 == panelLevel,
              let dimensions = window[kCGWindowBounds as String] as? [String: CGFloat],
              let width = dimensions["Width"], let height = dimensions["Height"],
              width >= 200, height >= 100 else { continue }
        return bundleID
    }
    return nil
}

func visibleVicinaePanelBundleID() -> String? {
    // Vicinae opens a panel without activating its application on macOS.
    var bundleIDByPID: [pid_t: String] = [:]
    for bundleID in vicinaeApps {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
            bundleIDByPID[app.processIdentifier] = bundleID
        }
    }
    guard !bundleIDByPID.isEmpty,
          let windows = CGWindowListCopyWindowInfo(
              [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID
          ) as? [[String: Any]] else { return nil }
    return firstVicinaePanelBundleID(in: windows, bundleIDByPID: bundleIDByPID)
}

func activeApplication() -> String? {
    return visibleVicinaePanelBundleID() ?? NSWorkspace.shared.frontmostApplication?.bundleIdentifier
}

func currentInputSourceID() -> String? {
    guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
          let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return nil }
    return Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String
}

func currentContext(for app: String?, inputSourceID: String?) -> Set<Context> {
    var active: Set<Context> = []
    if let app = app {
        active.insert(.contextReady)
        active.formUnion(appContexts[app] ?? [])
    }
    if let sourceID = inputSourceID, macSKKSourceIDs.contains(sourceID) {
        active.insert(.macskk)
    }
    return active
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["--print"] {
    let app = activeApplication()
    print(app ?? "(none)")
    let active = currentContext(for: app, inputSourceID: currentInputSourceID())
    print(active.map(\.rawValue).sorted().joined(separator: " "))
    exit(0)
}

guard arguments.count == 2, !arguments.contains("--print"),
      let port = NWEndpoint.Port(arguments[1]) else {
    fputs("Usage: kanata-context --print | HOST PORT\n", stderr)
    exit(2)
}
let host = NWEndpoint.Host(arguments[0])

var connection: NWConnection?
var sentContext: Set<Context>?
var ready = false

func keyActions(from previous: Set<Context>?, to active: Set<Context>) -> [(name: String, action: String)] {
    let releases = (previous ?? Set(Context.allCases)).subtracting(active)
    let presses = active.subtracting(previous ?? [])
    return releases.map(\.rawValue).sorted().map { ($0, "Release") }
        + presses.map(\.rawValue).sorted().map { ($0, "Press") }
}

func encodeKeyActions(_ actions: [(name: String, action: String)]) -> Data {
    let messages = actions.map { name, action in
        "{\"ActOnFakeKey\":{\"name\":\"\(name)\",\"action\":\"\(action)\"}}\n"
    }.joined()
    return Data(messages.utf8)
}

func updateContext() {
    guard let client = connection, ready else { return }
    let active = currentContext(for: activeApplication(), inputSourceID: currentInputSourceID())
    guard active != sentContext else { return }
    let actions = keyActions(from: sentContext, to: active)
    sentContext = active
    client.send(content: encodeKeyActions(actions), completion: .contentProcessed { error in
        if error != nil { client.cancel() }
    })
}

func receive(_ client: NWConnection) {
    client.receive(minimumIncompleteLength: 1, maximumLength: 4096) { _, _, complete, error in
        if complete || error != nil { client.cancel() }
        else { receive(client) }
    }
}

func connect() {
    let client = NWConnection(host: host, port: port, using: .tcp)
    connection = client
    client.stateUpdateHandler = { state in
        switch state {
        case .ready:
            ready = true
            sentContext = nil
            updateContext()
            receive(client)
        case .failed, .waiting:
            client.cancel()
        case .cancelled:
            ready = false
            connection = nil
            client.stateUpdateHandler = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { connect() }
        default:
            break
        }
    }
    client.start(queue: .main)
}

let timer = DispatchSource.makeTimerSource(queue: .main)
timer.setEventHandler(handler: updateContext)
timer.schedule(deadline: .now(), repeating: .milliseconds(100), leeway: .milliseconds(20))
timer.resume()
connect()
RunLoop.main.run()
