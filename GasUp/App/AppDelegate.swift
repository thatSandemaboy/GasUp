import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum Schedule {
        static let popupInterval: TimeInterval = 30 * 60
    }

    private let maximStore = MaximStore.seeded()
    private let presentationModel = PeekPresentationModel()

    private var peekPanelController: PeekPanelController!
    private var notchTriggerController: NotchTriggerController!
    private var statusItem: NSStatusItem!
    private var statusMenu: NSMenu!
    private var popupTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        updateLibraryStatus()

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
        notchTriggerController.start()
        startPopupTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        popupTimer?.invalidate()
        notchTriggerController.stop()
    }

    @objc
    private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            toggleFromStatusItem()
            return
        }

        if event.type == .rightMouseUp {
            statusItem.menu = statusMenu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
            return
        }

        toggleFromStatusItem()
    }

    @objc
    private func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "bolt.circle.fill", accessibilityDescription: "GasUp")
        statusItem.button?.imagePosition = .imageOnly
        statusItem.button?.target = self
        statusItem.button?.action = #selector(statusItemClicked(_:))
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show Fuel Now", action: #selector(showFuelNow(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Quit GasUp", action: #selector(quit(_:)), keyEquivalent: "q"))
        menu.items.forEach { $0.target = self }
        statusMenu = menu
    }

    @objc
    private func showFuelNow(_ sender: Any?) {
        showScheduledPopup()
    }

    private func toggleFromStatusItem() {
        guard let button = statusItem.button else {
            peekPanelController.hide()
            return
        }

        if peekPanelController.isVisible {
            peekPanelController.hide()
        } else {
            maximStore.chooseRandom()
            peekPanelController.showFromStatusItem(button: button)
        }
    }

    private func toggleFromNotch(triggerFrame: CGRect, on screen: NSScreen) {
        if peekPanelController.isVisible {
            peekPanelController.hide()
        } else {
            maximStore.chooseRandom()
            peekPanelController.showFromNotch(triggerFrame: triggerFrame, on: screen)
        }
    }

    private func startPopupTimer() {
        popupTimer?.invalidate()
        popupTimer = Timer.scheduledTimer(withTimeInterval: Schedule.popupInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.showScheduledPopup()
            }
        }
    }

    private func showScheduledPopup() {
        guard let screen = notchTriggerController.currentScreen ?? NSScreen.main ?? NSScreen.screens.first else {
            return
        }

        maximStore.chooseRandom()
        peekPanelController.showAmbient(on: screen)
    }

    private func updateLibraryStatus() {
        presentationModel.syncStatusText = "Loaded local Founders library"
    }
}
