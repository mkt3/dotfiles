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

let excludedApps: Set<String> = ["com.github.wez.wezterm", "org.gnu.Emacs", "com.apple.Terminal"]
let officeApps: Set<String> = ["com.microsoft.Excel", "com.microsoft.Powerpoint", "com.microsoft.Word"]
let vicinaeApps = ["com.vicinaehq.Vicinae", "com.vicinae.Vicinae"]
let escapeApps = Set(["com.tinyspeck.slackmacgap", "com.vivaldi.Vivaldi"] + vicinaeApps)
let macSKKPrefix = "net.mtgto.inputmethod.macSKK."
let macSKKModes: Set<String> = ["ascii", "hiragana", "katakana", "hankaku", "eisu"]

func activeApplication() -> String? {
    // Vicinae opens a panel without activating its application on macOS.
    let vicinaePID = Set(vicinaeApps.flatMap {
        NSRunningApplication.runningApplications(withBundleIdentifier: $0)
    }.map(\.processIdentifier))
    if !vicinaePID.isEmpty,
       let windows = CGWindowListCopyWindowInfo(
           [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID
       ) as? [[String: Any]] {
        let panelLevel = CGWindowLevelForKey(.statusWindow)
        for window in windows {
            guard let owner = window[kCGWindowOwnerPID as String] as? pid_t,
                  vicinaePID.contains(owner),
                  window[kCGWindowLayer as String] as? Int32 == panelLevel,
                  let dimensions = window[kCGWindowBounds as String] as? [String: CGFloat],
                  let width = dimensions["Width"], let height = dimensions["Height"],
                  width >= 200, height >= 100 else { continue }
            return vicinaeApps.first
        }
    }
    return NSWorkspace.shared.frontmostApplication?.bundleIdentifier
}

func currentContext(for app: String?) -> Set<Context> {
    var active: Set<Context> = []
    if let app = app {
        active.insert(.contextReady)
        if excludedApps.contains(app) { active.insert(.excluded) }
        if officeApps.contains(app) { active.insert(.office) }
        if app == "com.microsoft.Powerpoint" { active.insert(.powerpoint) }
        if escapeApps.contains(app) { active.insert(.ctrlGApp) }
        if app == "com.apple.finder" { active.insert(.finder) }
        if app == "com.tinyspeck.slackmacgap" { active.insert(.slack) }
    }
    if let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
       let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) {
        let sourceID = Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String
        if sourceID.hasPrefix(macSKKPrefix),
           macSKKModes.contains(String(sourceID.dropFirst(macSKKPrefix.count))) {
            active.insert(.macskk)
        }
    }
    return active
}

if CommandLine.arguments.contains("--print") {
    let app = activeApplication()
    print(app ?? "(none)")
    print(currentContext(for: app).map(\.rawValue).sorted().joined(separator: " "))
    exit(0)
}

guard CommandLine.arguments.count == 3,
      let port = NWEndpoint.Port(CommandLine.arguments[2]) else {
    fputs("Usage: kanata-context HOST PORT\n", stderr)
    exit(2)
}
let host = NWEndpoint.Host(CommandLine.arguments[1])

var connection: NWConnection?
var sentContext: Set<Context>?
var ready = false

func updateContext() {
    guard let client = connection, ready else { return }
    let active = currentContext(for: activeApplication())
    guard active != sentContext else { return }
    let previous = sentContext ?? Set(Context.allCases)
    let releases = previous.subtracting(active).map(\.rawValue).sorted().map { ($0, "Release") }
    let presses = active.subtracting(sentContext ?? []).map(\.rawValue).sorted().map { ($0, "Press") }
    let messages = (releases + presses).map { name, action in
        "{\"ActOnFakeKey\":{\"name\":\"\(name)\",\"action\":\"\(action)\"}}\n"
    }.joined()
    sentContext = active
    client.send(content: Data(messages.utf8), completion: .contentProcessed { error in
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
