import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let maximStore = MaximStore.seeded()
    private let presentationModel = PeekPresentationModel()
    private let library = MaximLibrary()
    private let preferences = Preferences()

    private var peekPanelController: PeekPanelController!
    private var notchTriggerController: NotchTriggerController!
    private var statusItem: NSStatusItem!
    private var popupTimer: Timer?
    private var resumeTimer: Timer?
    private var screensAreAsleep = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        reloadLibraryIfChanged()

        peekPanelController = PeekPanelController(
            maximStore: maximStore,
            presentationModel: presentationModel
        )

        notchTriggerController = NotchTriggerController(
            onOpenRequest: { [weak self] triggerFrame, screen in
                self?.peekPanelController.showFromNotch(triggerFrame: triggerFrame, on: screen)
            },
            onCloseRequest: { [weak self] in
                self?.peekPanelController.hide()
            },
            onToggleRequest: { [weak self] triggerFrame, screen in
                self?.toggleFromNotch(triggerFrame: triggerFrame, on: screen)
            },
            isPanelVisible: { [weak self] in
                self?.peekPanelController.isVisible ?? false
            },
            panelFrameProvider: { [weak self] in
                self?.peekPanelController.panelFrame
            },
            onHoverChanged: { [weak self] isHovered in
                self?.peekPanelController.setTriggerHovered(isHovered)
            }
        )

        setupStatusItem()
        observeScreenSleep()
        notchTriggerController.start()
        startPopupTimer()
        refreshPauseState()
    }

    func applicationWillTerminate(_ notification: Notification) {
        popupTimer?.invalidate()
        resumeTimer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        notchTriggerController.stop()
    }

    // MARK: - Status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.imagePosition = .imageOnly
        statusItem.button?.target = self
        statusItem.button?.action = #selector(statusItemClicked(_:))
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateStatusIcon()
    }

    private func updateStatusIcon() {
        let symbolName = preferences.isPaused ? "bolt.slash.circle.fill" : "bolt.circle.fill"
        let description = preferences.isPaused ? "GasUp, paused" : "GasUp"
        statusItem.button?.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description)
            ?? NSImage(systemSymbolName: "bolt.circle.fill", accessibilityDescription: description)
    }

    @objc
    private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            toggleFromStatusItem()
            return
        }

        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            statusItem.menu = makeStatusMenu()
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
            return
        }

        toggleFromStatusItem()
    }

    private func makeStatusMenu() -> NSMenu {
        reloadLibraryIfChanged()
        refreshPauseState()

        let menu = NSMenu()
        menu.autoenablesItems = false

        menu.addItem(makeItem("Show Fuel Now", action: #selector(showFuelNow(_:))))
        menu.addItem(.separator())

        if let pausedUntil = preferences.pausedUntil, preferences.isPaused {
            let time = pausedUntil.formatted(date: .omitted, time: .shortened)
            menu.addItem(makeItem("Paused Until \(time)", action: nil))
            menu.addItem(makeItem("Resume", action: #selector(resume(_:))))
        } else {
            menu.addItem(makeItem("Pause for an Hour", action: #selector(pauseForAnHour(_:))))
            menu.addItem(makeItem("Pause Until Tomorrow", action: #selector(pauseUntilTomorrow(_:))))
        }

        menu.addItem(.separator())

        for interval in PopupInterval.allCases {
            let item = makeItem(interval.title, action: #selector(selectInterval(_:)))
            item.tag = interval.rawValue
            item.state = interval == preferences.popupInterval ? .on : .off
            menu.addItem(item)
        }

        menu.addItem(.separator())
        menu.addItem(makeItem(librarySummary, action: nil))
        menu.addItem(makeItem("Edit Maxims…", action: #selector(editMaxims(_:))))
        menu.addItem(.separator())

        let loginItem = makeItem("Launch at Login", action: #selector(toggleLaunchAtLogin(_:)))
        loginItem.state = preferences.launchesAtLogin ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(.separator())
        menu.addItem(makeItem("Quit GasUp", action: #selector(quit(_:)), keyEquivalent: "q"))

        return menu
    }

    /// An item with no action is shown as a greyed-out label.
    private func makeItem(_ title: String, action: Selector?, keyEquivalent: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: keyEquivalent)
        item.target = self
        item.isEnabled = action != nil
        return item
    }

    private var librarySummary: String {
        let count = maximStore.count
        let noun = count == 1 ? "maxim" : "maxims"

        switch library.source {
        case .builtIn:
            return "\(count) built-in \(noun)"
        case .userFile:
            return "\(count) \(noun) from your file"
        }
    }

    // MARK: - Menu actions

    @objc
    private func showFuelNow(_ sender: Any?) {
        showPopup()
    }

    @objc
    private func pauseForAnHour(_ sender: Any?) {
        pause(.oneHour)
    }

    @objc
    private func pauseUntilTomorrow(_ sender: Any?) {
        pause(.untilTomorrow)
    }

    @objc
    private func resume(_ sender: Any?) {
        preferences.pausedUntil = nil
        refreshPauseState()
    }

    @objc
    private func selectInterval(_ sender: NSMenuItem) {
        guard let interval = PopupInterval(rawValue: sender.tag) else { return }
        preferences.popupInterval = interval
        startPopupTimer()
    }

    @objc
    private func editMaxims(_ sender: Any?) {
        do {
            try library.openForEditing()
        } catch {
            showAlert("GasUp couldn't open your maxims file.", error: error)
        }
    }

    @objc
    private func toggleLaunchAtLogin(_ sender: Any?) {
        do {
            try preferences.setLaunchesAtLogin(!preferences.launchesAtLogin)
        } catch {
            showAlert("GasUp couldn't change the Launch at Login setting.", error: error)
        }
    }

    @objc
    private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private func showAlert(_ message: String, error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = message
        alert.informativeText = error.localizedDescription
        NSApp.activate()
        alert.runModal()
    }

    // MARK: - Showing maxims

    private func toggleFromStatusItem() {
        guard let button = statusItem.button else {
            peekPanelController.hide()
            return
        }

        if peekPanelController.isVisible {
            peekPanelController.hide()
        } else {
            prepareNextMaxim()
            peekPanelController.showFromStatusItem(button: button)
        }
    }

    private func toggleFromNotch(triggerFrame: CGRect, on screen: NSScreen) {
        if peekPanelController.isVisible {
            peekPanelController.hide()
        } else {
            prepareNextMaxim()
            peekPanelController.showFromNotch(triggerFrame: triggerFrame, on: screen)
        }
    }

    private func showPopup() {
        guard let screen = notchTriggerController.currentScreen ?? NSScreen.main ?? NSScreen.screens.first else {
            return
        }

        prepareNextMaxim()
        peekPanelController.showAmbient(on: screen)
    }

    private func prepareNextMaxim() {
        reloadLibraryIfChanged()
        maximStore.showNext()
    }

    /// Picks up edits to the maxims file. Cheap enough to call before every showing.
    private func reloadLibraryIfChanged() {
        if let maxims = library.loadIfChanged() {
            maximStore.replaceMaxims(maxims)
        }
    }

    // MARK: - Schedule

    private func startPopupTimer() {
        popupTimer?.invalidate()
        popupTimer = Timer.scheduledTimer(
            withTimeInterval: preferences.popupInterval.seconds,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.showScheduledPopup()
            }
        }
    }

    private func showScheduledPopup() {
        refreshPauseState()

        // Stay quiet while paused, while nobody is looking, and while a maxim is already up.
        guard !preferences.isPaused, !screensAreAsleep, !peekPanelController.isVisible else {
            return
        }

        showPopup()
    }

    private func pause(_ option: PauseOption) {
        preferences.pausedUntil = option.resumeDate(from: Date())
        refreshPauseState()
    }

    /// Clears a pause that has run out, updates the menu bar icon, and arranges to do so again when the pause ends.
    private func refreshPauseState() {
        resumeTimer?.invalidate()
        resumeTimer = nil

        if let pausedUntil = preferences.pausedUntil {
            if preferences.isPaused {
                resumeTimer = Timer.scheduledTimer(
                    withTimeInterval: max(1, pausedUntil.timeIntervalSinceNow),
                    repeats: false
                ) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.refreshPauseState()
                    }
                }
            } else {
                preferences.pausedUntil = nil
            }
        }

        updateStatusIcon()
    }

    private func observeScreenSleep() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            self,
            selector: #selector(screensDidSleep(_:)),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(screensDidWake(_:)),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }

    @objc
    private func screensDidSleep(_ notification: Notification) {
        screensAreAsleep = true
    }

    @objc
    private func screensDidWake(_ notification: Notification) {
        screensAreAsleep = false
    }
}
