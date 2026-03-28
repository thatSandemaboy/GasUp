import SwiftUI

struct PeekCardView: View {
    private enum Layout {
        static let lifetime: TimeInterval = 5
        static let size = CGSize(width: 456, height: 278)
        static let cornerRadius: CGFloat = 32
        static let quoteMaxWidth: CGFloat = 344
    }

    @ObservedObject var maximStore: MaximStore
    @ObservedObject var presentationModel: PeekPresentationModel

    let onNext: () -> Void
    let onClose: () -> Void

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                glassBody
            } else {
                fallbackBody
            }
        }
        .frame(width: Layout.size.width, height: Layout.size.height)
        .clipShape(RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous))
        .shadow(color: Color.black.opacity(0.18), radius: 22, y: 14)
        .onHover { isHovered in
            presentationModel.isPanelHovered = isHovered
        }
    }

    private var quoteMetrics: QuoteMetrics {
        QuoteMetrics(for: maximStore.currentMaxim)
    }

    @available(macOS 26.0, *)
    private var glassBody: some View {
        GlassEffectContainer(spacing: 0) {
            ZStack {
                sleekBackground
                quoteStage
            }
            .overlay(alignment: .topTrailing) {
                controls(glassy: true)
                    .padding(16)
            }
            .overlay(alignment: .bottomLeading) {
                countdown
            }
            .glassEffect(.regular.tint(.white.opacity(0.025)), in: .rect(cornerRadius: Layout.cornerRadius))
        }
    }

    private var fallbackBody: some View {
        ZStack {
            sleekBackground
            quoteStage
        }
        .overlay(alignment: .topTrailing) {
            controls(glassy: false)
                .padding(16)
        }
        .overlay(alignment: .bottomLeading) {
            countdown
        }
        .background(.ultraThinMaterial)
        .overlay(border)
    }

    private var quoteStage: some View {
        VStack {
            Text(maximStore.currentMaxim)
                .font(.system(size: quoteMetrics.fontSize, weight: quoteMetrics.fontWeight, design: .default))
                .foregroundStyle(Color.black.opacity(0.82))
                .lineSpacing(quoteMetrics.lineSpacing)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: Layout.quoteMaxWidth)
                .padding(.horizontal, 40)
                .padding(.vertical, 30)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scaleEffect(presentationModel.isOpen ? 1 : 0.985)
                .opacity(presentationModel.isOpen ? 1 : 0.82)
                .animation(.easeOut(duration: 0.22), value: presentationModel.isOpen)
        }
    }

    @ViewBuilder
    private func controls(glassy: Bool) -> some View {
        HStack(spacing: 10) {
            nextButton(glassy: glassy)

            closeButton
        }
        .opacity(presentationModel.isPanelHovered ? 0.92 : 0.42)
        .animation(.easeOut(duration: 0.18), value: presentationModel.isPanelHovered)
    }

    @ViewBuilder
    private func nextButton(glassy: Bool) -> some View {
        if glassy, #available(macOS 26.0, *) {
            Button(action: onNext) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10, weight: .medium))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.glass)
            .tint(.black.opacity(0.2))
        } else {
            Button(action: onNext) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.black.opacity(0.5))
                    .frame(width: 24, height: 24)
                    .background(.black.opacity(0.04), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var closeButton: some View {
        if #available(macOS 26.0, *) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .medium))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.glass)
            .tint(.black.opacity(0.2))
        } else {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.black.opacity(0.5))
                    .frame(width: 24, height: 24)
                    .background(.black.opacity(0.04), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var sleekBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.82),
                            Color.white.opacity(0.7),
                            Color(red: 0.94, green: 0.95, blue: 0.97).opacity(0.62)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .background(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.26),
                            .clear,
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var countdown: some View {
        TimelineView(.animation) { context in
            let elapsed = context.date.timeIntervalSince(presentationModel.openedAt)
            let remaining = max(0, 1 - elapsed / Layout.lifetime)

            Capsule()
                .fill(.black.opacity(0.08))
                .frame(width: 86, height: 2)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.28))
                        .frame(width: max(4, 86 * remaining), height: 2)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
        }
    }

    private var border: some View {
        RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous)
            .strokeBorder(.black.opacity(0.05), lineWidth: 1)
            .overlay {
                RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.32),
                                .clear,
                                .black.opacity(0.02)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
    }
}

private struct QuoteMetrics {
    let fontSize: CGFloat
    let lineSpacing: CGFloat
    let fontWeight: Font.Weight

    init(for quote: String) {
        let length = quote.count

        switch length {
        case ..<70:
            fontSize = 36
            lineSpacing = 7
            fontWeight = .semibold
        case ..<120:
            fontSize = 31
            lineSpacing = 6
            fontWeight = .semibold
        case ..<180:
            fontSize = 27
            lineSpacing = 5
            fontWeight = .medium
        default:
            fontSize = 24
            lineSpacing = 4
            fontWeight = .medium
        }
    }
}
