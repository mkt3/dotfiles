import AppKit

private func reviewMinuteDue(at now: Date, calendar: Calendar, lastReviewMinute: Date?) -> Date? {
    guard calendar.component(.minute, from: now) == 59,
          let minute = calendar.dateInterval(of: .minute, for: now)?.start,
          lastReviewMinute != minute else { return nil }
    return minute
}

final class Reminder: NSObject {
    private enum Prompt: Equatable {
        case missingTask
        case review(String)

        func labels(snoozeMinutes: Int) -> (message: String, buttonTitle: String) {
            switch self {
            case .missingTask:
                return ("作業タスクが未設定です", "\(snoozeMinutes)分間閉じる")
            case .review(let task):
                return ("作業タスクを変更しますか？\n\(task)", "閉じる")
            }
        }
    }

    private let snoozeMinutes = 5
    private let taskFile: URL
    private var windows: [NSPanel] = []
    private var showAfter: Date?
    private var visiblePrompt: Prompt?
    private var lastReviewMinute: Date?

    init(taskFile: URL) {
        self.taskFile = taskFile
    }

    @objc func refresh() {
        let now = Date()
        let task = (try? String(contentsOf: taskFile, encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !task.isEmpty else {
            refreshMissingTask(at: now)
            return
        }

        showAfter = nil
        if let minute = reviewMinuteDue(at: now, calendar: .current, lastReviewMinute: lastReviewMinute) {
            lastReviewMinute = minute
            show(.review(task))
        } else if visiblePrompt != .review(task) {
            hide()
        }
    }

    private func refreshMissingTask(at now: Date) {
        if case .review = visiblePrompt { hide() }
        // Allow a minute to choose the next task after clocking out.
        guard let deadline = showAfter else {
            showAfter = now.addingTimeInterval(60)
            return
        }
        guard now >= deadline, visiblePrompt == nil else { return }
        show(.missingTask)
    }

    private func show(_ prompt: Prompt) {
        hide()
        visiblePrompt = prompt
        for screen in NSScreen.screens {
            let panel = makePanel(for: screen, prompt: prompt)
            panel.orderFrontRegardless()
            windows.append(panel)
        }
    }

    @objc func dismiss() {
        if visiblePrompt == .missingTask {
            showAfter = Date().addingTimeInterval(TimeInterval(snoozeMinutes * 60))
        }
        hide()
    }

    @objc func screensChanged() {
        if let prompt = visiblePrompt { show(prompt) }
        refresh()
    }

    private func makePanel(for screen: NSScreen, prompt: Prompt) -> NSPanel {
        let panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.setFrame(screen.frame, display: false)
        panel.level = .statusBar + 1
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = NSColor.black.withAlphaComponent(0.86)
        if let content = panel.contentView {
            configureContent(in: content, prompt: prompt)
        }
        return panel
    }

    private func configureContent(in content: NSView, prompt: Prompt) {
        let (message, buttonTitle) = prompt.labels(snoozeMinutes: snoozeMinutes)
        let title = NSTextField(wrappingLabelWithString: message)
        title.preferredMaxLayoutWidth = max(1, content.bounds.width - 80)
        title.alignment = .center
        title.textColor = .white
        title.font = .systemFont(ofSize: 32, weight: .semibold)
        let button = NSButton(title: buttonTitle, target: self, action: #selector(dismiss))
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
        visiblePrompt = nil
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
