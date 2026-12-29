import AppKit

private let japanHolidays = Set("@japanHolidays@".split(separator: " ").map(String.init))

private let japanCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

func isDayOff(_ date: Date) -> Bool {
    let day = japanCalendar.dateComponents([.year, .month, .day, .weekday], from: date)
    if day.weekday == 1 || day.weekday == 7 { return true }
    return japanHolidays.contains(String(format: "%04d-%02d-%02d", day.year!, day.month!, day.day!))
}

final class Reminder: NSObject {
    private enum Prompt: Equatable {
        case appointment(String)
        case missingTask

        func labels(snoozeMinutes: Int) -> (message: String, buttonTitle: String) {
            switch self {
            case .appointment(let message):
                return (message, "閉じる")
            case .missingTask:
                return ("作業タスクが未設定です", "\(snoozeMinutes)分間閉じる")
            }
        }
    }

    private let snoozeMinutes = 5
    private let taskFile: URL?
    private var windows: [NSPanel] = []
    private var showAfter: Date?
    private var visiblePrompt: Prompt?
    private var directoryWatcher: DispatchSourceFileSystemObject?
    private var fileWatcher: DispatchSourceFileSystemObject?
    private var timer: Timer?

    init(taskFile: URL?) {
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

    private func watchTaskFile(_ taskFile: URL) {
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
        guard let taskFile else { return }
        watchTaskFile(taskFile)
        let now = Date()
        if isDayOff(now) {
            showAfter = nil
            hide()
            scheduleRefresh(at: nil, now: now)
            return
        }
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
        hide()
        scheduleRefresh(at: nil, now: now)
    }

    private func scheduleRefresh(at deadline: Date?, now: Date) {
        timer?.invalidate()
        // On first login Emacs may not have created its state directory yet.
        let retry = now.addingTimeInterval(5)
        let midnight = japanCalendar.dateInterval(of: .day, for: now)!.end
        var next = min(deadline ?? midnight, midnight)
        if directoryWatcher == nil && !isDayOff(now) { next = min(next, retry) }
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in self?.refresh() }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func timeChanged(_ notification: Notification) {
        DispatchQueue.main.async { self.refresh() }
    }

    private func refreshMissingTask(at now: Date) {
        // Allow a minute to choose the next task after clocking out.
        guard let deadline = showAfter else {
            showAfter = now.addingTimeInterval(60)
            return
        }
        guard now >= deadline, visiblePrompt == nil else { return }
        show(.missingTask)
    }

    func showAppointment(_ message: String) {
        show(.appointment(message))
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
        if case .appointment = visiblePrompt { NSApp.terminate(nil); return }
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
    fputs("Usage: org-task-reminder TASK_FILE | --appointment\n", stderr)
    exit(2)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let argument = CommandLine.arguments[1]
let reminder = Reminder(taskFile: argument == "--appointment" ? nil : URL(fileURLWithPath: argument))
NotificationCenter.default.addObserver(reminder, selector: #selector(Reminder.screensChanged),
                                       name: NSApplication.didChangeScreenParametersNotification, object: nil)
if argument == "--appointment" {
    let data = FileHandle.standardInput.readDataToEndOfFile()
    guard !data.isEmpty else { exit(2) }
    reminder.showAppointment(String(decoding: data, as: UTF8.self))
} else {
    NSWorkspace.shared.notificationCenter.addObserver(reminder, selector: #selector(Reminder.timeChanged(_:)),
                                                  name: NSWorkspace.didWakeNotification, object: nil)
    for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
        NotificationCenter.default.addObserver(reminder, selector: #selector(Reminder.timeChanged(_:)),
                                               name: name, object: nil)
    }
    reminder.refresh()
}
app.run()
