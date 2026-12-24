import Combine
import Foundation

final class PeekPresentationModel: ObservableObject {
    @Published var isOpen = false
    @Published var isTriggerHovered = false
    @Published var isPanelHovered = false
    @Published var countdown = Countdown(duration: ReadingTime.minimum, now: Date())
}
