import AppKit
import Foundation

struct IconWriter {
    let destination: URL

    func run() throws {
        let specs: [(name: String, size: CGFloat)] = [
            ("icon_16x16.png", 16),
            ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32),
            ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128),
            ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256),
            ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512),
            ("icon_512x512@2x.png", 1024),
        ]

        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

        for spec in specs {
            let image = makeIcon(size: spec.size)
            let outputURL = destination.appendingPathComponent(spec.name)
            try write(image: image, to: outputURL)
        }
    }

    private func makeIcon(size: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()

        let rect = NSRect(origin: .zero, size: image.size)
        let radius = size * 0.22

        let gradient = NSGradient(colors: [
            NSColor(calibratedRed: 0.97, green: 0.98, blue: 1.0, alpha: 1),
            NSColor(calibratedRed: 0.85, green: 0.9, blue: 0.97, alpha: 1),
        ])!
        gradient.draw(in: NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius), angle: 90)

        let borderRect = rect.insetBy(dx: size * 0.018, dy: size * 0.018)
        NSColor(calibratedWhite: 1.0, alpha: 0.55).setStroke()
        let border = NSBezierPath(roundedRect: borderRect, xRadius: radius * 0.88, yRadius: radius * 0.88)
        border.lineWidth = max(1, size * 0.018)
        border.stroke()

        let tint = NSColor(calibratedRed: 0.09, green: 0.12, blue: 0.18, alpha: 0.92)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size * 0.46, weight: .bold),
            .foregroundColor: tint,
            .paragraphStyle: paragraph,
        ]
        let glyph = NSString(string: "G")
        let glyphRect = NSRect(
            x: 0,
            y: size * 0.18,
            width: size,
            height: size * 0.54
        )
        glyph.draw(in: glyphRect, withAttributes: attributes)

        image.unlockFocus()
        return image
    }

    private func write(image: NSImage, to url: URL) throws {
        guard
            let tiff = image.tiffRepresentation,
            let rep = NSBitmapImageRep(data: tiff),
            let data = rep.representation(using: .png, properties: [:])
        else {
            throw NSError(domain: "IconWriter", code: 1)
        }

        try data.write(to: url, options: .atomic)
    }
}

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try IconWriter(destination: output).run()
