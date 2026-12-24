import AppKit

@MainActor
final class NotchTriggerController: NSObject {
    private enum Layout {
        static let triggerSize = CGSize(width: 240, height: 32)
        static let topInset: CGFloat = 6
        static let notchPadding: CGFloat = 6
    }

    private let onOpenRequest: (CGRect, NSScreen) -> Void
    private let onCloseRequest: () -> Void
    private let onToggleRequest: (CGRect, NSScreen) -> Void
    private let isPanelVisible: () -> Bool
    private let panelFrameProvider: () -> CGRect?
    private let onHoverChanged: (Bool) -> Void

    private var window: NSWindow?
    private var trackingView: NotchTrackingView?
    private var delayedCloseWorkItem: DispatchWorkItem?

    init(
        onOpenRequest: @escaping (CGRect, NSScreen) -> Void,
        onCloseRequest: @escaping () -> Void,
        onToggleRequest: @escaping (CGRect, NSScreen) -> Void,
        isPanelVisible: @escaping () -> Bool,
        panelFrameProvider: @escaping () -> CGRect?,
        onHoverChanged: @escaping (Bool) -> Void
    ) {
        self.onOpenRequest = onOpenRequest
        self.onCloseRequest = onCloseRequest
        self.onToggleRequest = onToggleRequest
        self.isPanelVisible = isPanelVisible
        self.panelFrameProvider = panelFrameProvider
        self.onHoverChanged = onHoverChanged
    }

    func start() {
        createWindowIfNeeded()
        repositionWindow()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(repositionWindow),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func stop() {
        NotificationCenter.default.removeObserver(self)
        delayedCloseWorkItem?.cancel()
        window?.orderOut(nil)
    }

    var currentScreen: NSScreen? {
        window?.screen ?? NSScreen.main ?? NSScreen.screens.first
    }

    @objc
    private func repositionWindow() {
        guard let window else { return }
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return }

        let frame = triggerFrame(on: screen)
        window.setFrame(frame, display: true)
        window.orderFrontRegardless()
    }

    private func createWindowIfNeeded() {
        guard window == nil else { return }

        let trackingView = NotchTrackingView()
        trackingView.onMouseEntered = { [weak self] in
            self?.handleMouseEntered()
        }
        trackingView.onMouseExited = { [weak self] in
            self?.handleMouseExited()
        }
        trackingView.onMouseClicked = { [weak self] in
            self?.handleMouseClicked()
        }

        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: Layout.triggerSize),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.level = .statusBar
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.ignoresMouseEvents = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isMovable = false
        window.contentView = trackingView
        window.alphaValue = 0.01

        self.window = window
        self.trackingView = trackingView
    }

    private func handleMouseEntered() {
        delayedCloseWorkItem?.cancel()
        onHoverChanged(true)

        guard let frame = window?.frame, let screen = window?.screen ?? NSScreen.main else {
            return
        }

        if !isPanelVisible() {
            onOpenRequest(frame, screen)
        }
    }

    private func handleMouseExited() {
        onHoverChanged(false)
        scheduleCloseIfNeeded()
    }

    private func handleMouseClicked() {
        delayedCloseWorkItem?.cancel()
        guard let frame = window?.frame, let screen = window?.screen ?? NSScreen.main else {
            return
        }

        onToggleRequest(frame, screen)
    }

    private func scheduleCloseIfNeeded() {
        delayedCloseWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            guard self.isPanelVisible() else { return }
            guard !self.pointerIsInsideInteractiveRegion() else { return }
            self.onCloseRequest()
        }

        delayedCloseWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: workItem)
    }

    private func pointerIsInsideInteractiveRegion() -> Bool {
        let mouseLocation = NSEvent.mouseLocation

        if let windowFrame = window?.frame, windowFrame.contains(mouseLocation) {
            return true
        }

        if let panelFrame = panelFrameProvider(), panelFrame.contains(mouseLocation) {
            return true
        }

        return false
    }

    private func triggerFrame(on screen: NSScreen) -> CGRect {
        // On a notched display, cover the notch itself so the menu bar on either side stays clickable.
        if let notchFrame = NotchGeometry.notchFrame(
            screenFrame: screen.frame,
            topInset: screen.safeAreaInsets.top,
            leftAreaWidth: screen.auxiliaryTopLeftArea?.width,
            rightAreaWidth: screen.auxiliaryTopRightArea?.width,
            padding: Layout.notchPadding
        ) {
            return notchFrame
        }

        let x = screen.frame.midX - Layout.triggerSize.width / 2
        let y = screen.frame.maxY - Layout.triggerSize.height - Layout.topInset
        return CGRect(origin: CGPoint(x: x, y: y), size: Layout.triggerSize)
    }
}

@MainActor
private final class NotchTrackingView: NSView {
    var onMouseEntered: (() -> Void)?
    var onMouseExited: (() -> Void)?
    var onMouseClicked: (() -> Void)?

    private var trackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingArea {
            removeTrackingArea(trackingArea)
        }

        let trackingArea = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingArea)
        self.trackingArea = trackingArea
    }

    override func mouseEntered(with event: NSEvent) {
        onMouseEntered?()
    }

    override func mouseExited(with event: NSEvent) {
        onMouseExited?()
    }

    override func mouseDown(with event: NSEvent) {
        onMouseClicked?()
    }
}
