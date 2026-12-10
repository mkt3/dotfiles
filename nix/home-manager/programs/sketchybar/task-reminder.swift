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
    private var directoryWatcher: DispatchSourceFileSystemObject?
    private var fileWatcher: DispatchSourceFileSystemObject?
    private var timer: Timer?

    init(taskFile: URL) {
        self.taskFile = taskFile
    }

    private func watch(_ url: URL, events: DispatchSource.FileSystemEvent,
                       onChange: @escaping () -> Void) -> DispatchSourceFileSystemObject? {
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return nil }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: events, queue: .main)
        source.setEventHandler(handler: onChange)
        source.setCancelHandler { close(fd) }
        source.resume()
        return source
    }

    private func watchTaskFile() {
        if directoryWatcher == nil {
            let directory = taskFile.deletingLastPathComponent()
            directoryWatcher = watch(directory, events: [.write, .rename, .delete, .revoke]) { [weak self] in
                guard let self else { return }
                // A directory change can replace the file (or the directory) with a new inode.
                self.directoryWatcher?.cancel()
                self.directoryWatcher = nil
                self.fileWatcher?.cancel()
                self.fileWatcher = nil
                self.refresh()
            }
        }
        if fileWatcher == nil {
            fileWatcher = watch(taskFile, events: [.write, .extend, .attrib]) { [weak self] in self?.refresh() }
        }
    }

    func refresh() {
        watchTaskFile()
        let now = Date()
        let task: String
        do {
            task = try String(contentsOf: taskFile, encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        } catch CocoaError.fileReadNoSuchFile {
            task = ""
        } catch {
            scheduleRefresh(at: now.addingTimeInterval(5), now: now)
            return
        }
        guard !task.isEmpty else {
            refreshMissingTask(at: now)
            scheduleRefresh(at: visiblePrompt == nil ? showAfter : nil, now: now)
            return
        }

        showAfter = nil
        if let minute = reviewMinuteDue(at: now, calendar: .current, lastReviewMinute: lastReviewMinute) {
            lastReviewMinute = minute
            show(.review(task))
        } else if visiblePrompt != .review(task) {
            hide()
        }
        let nextReview = Calendar.current.nextDate(after: now, matching: DateComponents(minute: 59, second: 0),
                                                   matchingPolicy: .nextTime)
        scheduleRefresh(at: nextReview, now: now)
    }

    private func scheduleRefresh(at deadline: Date?, now: Date) {
        timer?.invalidate()
        // On first login Emacs may not have created its state directory yet.
        let retry = now.addingTimeInterval(5)
        let next = directoryWatcher == nil ? min(deadline ?? retry, retry) : deadline
        guard let next else { return }
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in self?.refresh() }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func timeChanged(_ notification: Notification) {
        DispatchQueue.main.async { self.refresh() }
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
        refresh()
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
NSWorkspace.shared.notificationCenter.addObserver(reminder, selector: #selector(Reminder.timeChanged(_:)),
                                                  name: NSWorkspace.didWakeNotification, object: nil)
for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
    NotificationCenter.default.addObserver(reminder, selector: #selector(Reminder.timeChanged(_:)),
                                           name: name, object: nil)
}
reminder.refresh()
app.run()
