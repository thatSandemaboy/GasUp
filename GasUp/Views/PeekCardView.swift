import SwiftUI

struct PeekCardView: View {
    private enum Layout {
        static let size = CGSize(width: 456, height: 278)
        static let cornerRadius: CGFloat = 32
        static let quoteMaxWidth: CGFloat = 344
        static let copiedFeedbackSeconds = 1.2
    }

    @ObservedObject var maximStore: MaximStore
    @ObservedObject var presentationModel: PeekPresentationModel

    let onNext: () -> Void
    let onCopy: () -> Void
    let onClose: () -> Void
    let onHoverChanged: (Bool) -> Void

    @State private var copiedAt: Date?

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
            onHoverChanged(isHovered)
        }
        .task(id: copiedAt) {
            guard copiedAt != nil else { return }
            try? await Task.sleep(for: .seconds(Layout.copiedFeedbackSeconds))
            if !Task.isCancelled {
                copiedAt = nil
            }
        }
    }

    private var quoteMetrics: QuoteMetrics {
        QuoteMetrics(for: maximStore.current.text)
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
        VStack(spacing: 12) {
            // Long maxims from a personal library shrink to fit instead of running off the card.
            Text(maximStore.current.text)
                .font(.system(size: quoteMetrics.fontSize, weight: quoteMetrics.fontWeight, design: .default))
                .foregroundStyle(Color.black.opacity(0.82))
                .lineSpacing(quoteMetrics.lineSpacing)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: Layout.quoteMaxWidth)

            if let author = maximStore.current.author {
                Text(author)
                    .font(.system(size: 13, weight: .medium, design: .default))
                    .foregroundStyle(Color.black.opacity(0.46))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: Layout.quoteMaxWidth)
            }
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scaleEffect(presentationModel.isOpen ? 1 : 0.985)
        .opacity(presentationModel.isOpen ? 1 : 0.82)
        .animation(.easeOut(duration: 0.22), value: presentationModel.isOpen)
    }

    private func controls(glassy: Bool) -> some View {
        HStack(spacing: 10) {
            controlButton(
                copiedAt == nil ? "doc.on.doc" : "checkmark",
                label: copiedAt == nil ? "Copy" : "Copied",
                glassy: glassy
            ) {
                onCopy()
                copiedAt = Date()
            }

            controlButton("arrow.clockwise", label: "Another", glassy: glassy, action: onNext)

            controlButton("xmark", label: "Close", glassy: glassy, action: onClose)
        }
        .opacity(presentationModel.isPanelHovered ? 0.92 : 0.42)
        .animation(.easeOut(duration: 0.18), value: presentationModel.isPanelHovered)
    }

    @ViewBuilder
    private func controlButton(
        _ systemName: String,
        label: String,
        glassy: Bool,
        action: @escaping () -> Void
    ) -> some View {
        if glassy, #available(macOS 26.0, *) {
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: 10, weight: .medium))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.glass)
            .tint(.black.opacity(0.2))
            .help(label)
            .accessibilityLabel(label)
        } else {
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.black.opacity(0.5))
                    .frame(width: 24, height: 24)
                    .background(.black.opacity(0.04), in: Circle())
            }
            .buttonStyle(.plain)
            .help(label)
            .accessibilityLabel(label)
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
            let remaining = presentationModel.countdown.fraction(at: context.date)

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
        case ..<260:
            fontSize = 24
            lineSpacing = 4
            fontWeight = .medium
        default:
            fontSize = 20
            lineSpacing = 3
            fontWeight = .medium
        }
    }
}
