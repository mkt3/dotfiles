import AppKit

final class Reminder: NSObject {
    private let snoozeMinutes = 5
    private let taskFile: URL
    private var windows: [NSPanel] = []
    private var showAfter: Date?

    init(taskFile: URL) {
        self.taskFile = taskFile
    }

    @objc func refresh() {
        let task = try? String(contentsOf: taskFile, encoding: .utf8)
        if let task = task, !task.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            showAfter = nil
            hide()
            return
        }

        // Switching Org clocks briefly clears the status file.
        guard let deadline = showAfter else {
            showAfter = Date().addingTimeInterval(3)
            return
        }
        guard Date() >= deadline, windows.isEmpty else { return }
        for screen in NSScreen.screens {
            let panel = makePanel(for: screen)
            panel.orderFrontRegardless()
            windows.append(panel)
        }
    }

    @objc func snooze() {
        showAfter = Date().addingTimeInterval(TimeInterval(snoozeMinutes * 60))
        hide()
    }

    @objc func screensChanged() {
        hide()
        refresh()
    }

    private func makePanel(for screen: NSScreen) -> NSPanel {
        let panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.setFrame(screen.frame, display: false)
        panel.level = .statusBar + 1
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = NSColor.black.withAlphaComponent(0.86)
        if let content = panel.contentView {
            configureContent(in: content)
        }
        return panel
    }

    private func configureContent(in content: NSView) {
        let title = NSTextField(labelWithString: "作業タスクが未設定です")
        title.textColor = .white
        title.font = .systemFont(ofSize: 32, weight: .semibold)
        let button = NSButton(title: "\(snoozeMinutes)分間閉じる", target: self, action: #selector(snooze))
        let stack = NSStackView(views: [title, button])
        stack.orientation = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
        ])
    }

    private func hide() {
        for panel in windows { panel.orderOut(nil) }
        windows.removeAll()
    }
}

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: org-task-reminder TASK_FILE\n", stderr)
    exit(2)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let reminder = Reminder(taskFile: URL(fileURLWithPath: CommandLine.arguments[1]))
NotificationCenter.default.addObserver(reminder, selector: #selector(Reminder.screensChanged),
                                       name: NSApplication.didChangeScreenParametersNotification, object: nil)
Timer.scheduledTimer(timeInterval: 1, target: reminder, selector: #selector(Reminder.refresh),
                     userInfo: nil, repeats: true)
app.run()
