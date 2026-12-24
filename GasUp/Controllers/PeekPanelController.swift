import AppKit
import SwiftUI

@MainActor
final class PeekPanelController: NSObject {
    private enum Layout {
        static let panelSize = CGSize(width: 456, height: 278)
        static let statusPadding: CGFloat = 10
        static let notchOverlap: CGFloat = 12
        static let screenInset: CGFloat = 8
    }

    private let maximStore: MaximStore
    private let presentationModel: PeekPresentationModel

    private var panel: NSPanel?
    private var hostingController: NSHostingController<PeekCardView>?
    private var escapeMonitor: Any?
    private var autoDismissWorkItem: DispatchWorkItem?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    var panelFrame: CGRect? {
        panel?.frame
    }

    init(maximStore: MaximStore, presentationModel: PeekPresentationModel) {
        self.maximStore = maximStore
        self.presentationModel = presentationModel
    }

    func showFromNotch(triggerFrame: CGRect, on screen: NSScreen) {
        let frame = panelFrame(for: .notch(triggerFrame), on: screen)
        show(frame: frame)
    }

    func showAmbient(on screen: NSScreen) {
        let frame = panelFrame(for: .ambient, on: screen)
        show(frame: frame)
    }

    func showFromStatusItem(button: NSStatusBarButton) {
        guard let window = button.window else { return }
        let buttonFrame = window.convertToScreen(button.frame)
        let screen = window.screen ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }
        let frame = panelFrame(for: .statusItem(buttonFrame), on: screen)
        show(frame: frame)
    }

    func hide() {
        autoDismissWorkItem?.cancel()
        autoDismissWorkItem = nil
        presentationModel.isOpen = false
        presentationModel.isPanelHovered = false
        panel?.orderOut(nil)
        removeEscapeMonitor()
    }

    func setTriggerHovered(_ isHovered: Bool) {
        presentationModel.isTriggerHovered = isHovered
        updateCountdownHold()
    }

    private func setPanelHovered(_ isHovered: Bool) {
        presentationModel.isPanelHovered = isHovered
        updateCountdownHold()
    }

    private func show(frame: CGRect) {
        autoDismissWorkItem?.cancel()
        let panel = makePanelIfNeeded()
        panel.setFrame(frame, display: true)
        presentationModel.isOpen = true
        panel.orderFrontRegardless()
        installEscapeMonitorIfNeeded()
        startCountdown()
    }

    private var isPointerOverCard: Bool {
        presentationModel.isPanelHovered || presentationModel.isTriggerHovered
    }

    /// Gives the maxim on screen its full reading time, starting now.
    private func startCountdown() {
        let now = Date()
        var countdown = Countdown(duration: ReadingTime.seconds(for: maximStore.current), now: now)

        if isPointerOverCard {
            countdown.hold(at: now)
        }

        presentationModel.countdown = countdown
        scheduleAutoDismiss()
    }

    /// Stops the clock while the pointer is over the card or the notch, and restarts it afterwards.
    private func updateCountdownHold() {
        guard isVisible else { return }

        let now = Date()
        var countdown = presentationModel.countdown

        if isPointerOverCard {
            countdown.hold(at: now)
        } else {
            countdown.resume(at: now)
        }

        guard countdown != presentationModel.countdown else { return }

        presentationModel.countdown = countdown
        scheduleAutoDismiss()
    }

    private func showNextMaxim() {
        maximStore.showNext()
        startCountdown()
    }

    private func copyCurrentMaxim() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(maximStore.current.attributed, forType: .string)
    }

    private func makePanelIfNeeded() -> NSPanel {
        if let panel {
            hostingController?.rootView = makeRootView()
            return panel
        }

        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: Layout.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovable = false
        panel.isMovableByWindowBackground = false

        let hostingController = NSHostingController(rootView: makeRootView())
        hostingController.view.frame = CGRect(origin: .zero, size: Layout.panelSize)
        panel.contentViewController = hostingController

        self.panel = panel
        self.hostingController = hostingController
        return panel
    }

    private func makeRootView() -> PeekCardView {
        PeekCardView(
            maximStore: maximStore,
            presentationModel: presentationModel,
            onNext: { [weak self] in
                self?.showNextMaxim()
            },
            onCopy: { [weak self] in
                self?.copyCurrentMaxim()
            },
            onClose: { [weak self] in
                self?.hide()
            },
            onHoverChanged: { [weak self] isHovered in
                self?.setPanelHovered(isHovered)
            }
        )
    }

    private func installEscapeMonitorIfNeeded() {
        guard escapeMonitor == nil else { return }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53, self?.isVisible == true {
                self?.hide()
                return nil
            }

            return event
        }
    }

    private func removeEscapeMonitor() {
        if let escapeMonitor {
            NSEvent.removeMonitor(escapeMonitor)
            self.escapeMonitor = nil
        }
    }

    private func scheduleAutoDismiss() {
        autoDismissWorkItem?.cancel()
        autoDismissWorkItem = nil

        let countdown = presentationModel.countdown
        guard !countdown.isHeld else { return }

        let workItem = DispatchWorkItem { [weak self] in
            self?.hide()
        }

        autoDismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + countdown.remaining(at: Date()), execute: workItem)
    }

    private func panelFrame(for anchor: Anchor, on screen: NSScreen) -> CGRect {
        let visibleFrame = screen.visibleFrame
        let width = Layout.panelSize.width
        let height = Layout.panelSize.height

        var origin: CGPoint

        switch anchor {
        case .notch(let triggerFrame):
            origin = CGPoint(
                x: triggerFrame.midX - width / 2,
                y: triggerFrame.minY - height + Layout.notchOverlap
            )
        case .statusItem(let buttonFrame):
            origin = CGPoint(
                x: buttonFrame.midX - width / 2,
                y: buttonFrame.minY - height - Layout.statusPadding
            )
        case .ambient:
            origin = CGPoint(
                x: screen.frame.midX - width / 2,
                y: screen.visibleFrame.maxY - height + Layout.notchOverlap
            )
        }

        origin.x = max(visibleFrame.minX + Layout.screenInset, min(origin.x, visibleFrame.maxX - width - Layout.screenInset))
        origin.y = max(visibleFrame.minY + Layout.screenInset, min(origin.y, visibleFrame.maxY - height))

        return CGRect(origin: origin, size: Layout.panelSize)
    }

    private enum Anchor {
        case notch(CGRect)
        case statusItem(CGRect)
        case ambient
    }
}
