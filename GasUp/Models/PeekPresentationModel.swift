import Combine
import Foundation

final class PeekPresentationModel: ObservableObject {
    @Published var isOpen = false
    @Published var isTriggerHovered = false
    @Published var isPanelHovered = false
    @Published var openedAt = Date()
    @Published var syncStatusText = "Loading local library..."
}
