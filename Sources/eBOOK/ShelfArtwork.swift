import SwiftUI
import UIKit

enum ReaderPalette {
    static let accent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.56, green: 0.82, blue: 0.74, alpha: 1)
            : UIColor(red: 0.10, green: 0.36, blue: 0.31, alpha: 1)
    })
    static let paper = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.075, green: 0.097, blue: 0.10, alpha: 1)
            : UIColor(red: 0.982, green: 0.978, blue: 0.961, alpha: 1)
    })
}

/// A small original landscape, selected deterministically from the book's
/// existing fingerprint. Never decodes a large, possibly untrusted cover.
struct ShelfArtwork: View {
    let seed: UInt8
    private static let inks: [(Double, Double, Double)] = [
        (0.12, 0.34, 0.30), (0.49, 0.24, 0.18), (0.17, 0.27, 0.42),
        (0.44, 0.31, 0.17), (0.32, 0.26, 0.38), (0.27, 0.34, 0.21)
    ]

    init(seed: UInt8) { self.seed = seed }
    init(book: BookRecord) { seed = UInt8(book.fingerprint.prefix(2), radix: 16) ?? 0 }

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            let base = Self.inks[Int(seed) % Self.inks.count]
            let ink = Color(red: base.0, green: base.1, blue: base.2)
            let ivory = Color(red: 1, green: 0.93, blue: 0.75)
            let bounds = Path(CGRect(origin: .zero, size: size))
            context.fill(bounds, with: .color(ink))
            context.fill(bounds, with: .linearGradient(Gradient(colors: [.clear, ivory.opacity(0.48)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.68)))
            let sun = CGRect(x: w * (0.25 + 0.07 * CGFloat(seed % 6)), y: h * 0.21,
                             width: w * 0.23, height: w * 0.23)
            context.fill(Path(ellipseIn: sun), with: .color(ivory))
            for i in 0..<4 {
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: h))
                for x in 0...32 {
                    let t = CGFloat(x) / 32
                    let phase = CGFloat(seed) * 0.82 + CGFloat(i) * 2.1
                    let wave = 0.071 * sin(t * 5 + phase) + 0.035 * cos(t * 9 - phase)
                    let height = 0.48 + CGFloat(i) * 0.118 + wave
                    ridge.addLine(to: CGPoint(x: w * t, y: height * h))
                }
                ridge.addLine(to: CGPoint(x: w, y: h))
                ridge.closeSubpath()
                context.fill(ridge, with: .color(ink.opacity(0.50 + Double(i) * 0.15)))
                context.stroke(ridge, with: .color(ivory.opacity(0.33)), lineWidth: 0.6)
            }
            context.fill(Path(CGRect(x: 0, y: 0, width: w * 0.10, height: h)), with: .color(.black.opacity(0.17)))
            context.fill(Path(CGRect(x: w * 0.10, y: 0, width: 0.8, height: h)), with: .color(.white.opacity(0.32)))
        }
        .aspectRatio(0.70, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 3, x: 1, y: 3)
        .accessibilityHidden(true)
    }
}

struct ShelfBookRow: View {
    let book: BookRecord
    let recent: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 18) {
            if !typeSize.isAccessibilitySize {
                ShelfArtwork(book: book).frame(width: recent ? 86 : 58)
            }
            VStack(alignment: .leading, spacing: recent ? 9 : 6) {
                if recent {
                    Label("继续阅读", systemImage: "bookmark.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(ReaderPalette.accent)
                }
                Text(book.title)
                    .font(.system(recent ? .title2 : .headline, design: .serif, weight: .semibold))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if let author = book.author, !author.isEmpty {
                        Text(author).font(.subheadline).lineLimit(1)
                    }
                    Text(book.format).font(.caption.weight(.medium)).fixedSize()
                }
                .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    if !typeSize.isAccessibilitySize {
                        ProgressView(value: min(1, max(0, book.readingProgress)))
                            .tint(ReaderPalette.accent).accessibilityHidden(true)
                    }
                    Text(ReaderLocalization.format("已读 %d%%", Int(min(1, max(0, book.readingProgress)) * 100)))
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, recent ? 18 : 11)
        .contentShape(Rectangle())
    }
}
