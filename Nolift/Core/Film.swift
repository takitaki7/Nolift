import AVFoundation
import UIKit

/// 線が描かれていく縦長の動画（MP4）を、端末の中だけで作る。Web版と同じ見た目。
enum Film {
    static let size = CGSize(width: 1080, height: 1920)
    static let fps = 30

    enum Failure: Error { case writer, buffer }

    struct Timing {
        let wait = 0.5
        let line: Double
        let rest = 1.8
        init(milliseconds: Double) { line = min(max(milliseconds / 1000, 1.6), 4) }
        var frames: Int { Int(((wait + line + rest) * Double(Film.fps)).rounded()) }
        func fraction(at seconds: Double) -> Double { min(max((seconds - wait) / line, 0), 1) }
    }

    /// 動画に入るのは線と文字数だけ。答えとニックネームは受け取らない。
    static func make(points: [Point], milliseconds: Double, letters: Int, language: Language) async throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("film-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("nolift.mp4")
        do {
            try await write(to: url, points: points, timing: Timing(milliseconds: milliseconds), letters: letters, language: language)
            return url
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    static func remove(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    private static func write(to url: URL, points: [Point], timing: Timing, letters: Int, language: Language) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2
            ],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 5_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width),
            kCVPixelBufferHeightKey as String: Int(size.height),
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ])
        guard writer.canAdd(input) else { throw Failure.writer }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? Failure.writer }
        writer.startSession(atSourceTime: .zero)
        do {
            let background = backdrop(letters: letters, language: language)
            for index in 0..<timing.frames {
                while !input.isReadyForMoreMediaData {
                    try Task.checkCancellation()
                    guard writer.status == .writing else { throw writer.error ?? Failure.writer }
                    try await Task.sleep(for: .milliseconds(4))
                }
                try Task.checkCancellation()
                try autoreleasepool {
                    guard let pool = adaptor.pixelBufferPool else { throw writer.error ?? Failure.buffer }
                    var made: CVPixelBuffer?
                    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
                    guard let buffer = made else { throw Failure.buffer }
                    try draw(points, fraction: timing.fraction(at: Double(index) / Double(fps)), over: background, into: buffer)
                    guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: CMTimeScale(fps))) else {
                        throw writer.error ?? Failure.writer
                    }
                }
            }
            input.markAsFinished()
            writer.endSession(atSourceTime: CMTime(value: CMTimeValue(timing.frames), timescale: CMTimeScale(fps)))
            await writer.finishWriting()
            guard writer.status == .completed else { throw writer.error ?? Failure.writer }
        } catch {
            if writer.status == .writing { writer.cancelWriting() }
            throw error
        }
    }

    private static let paper = CGRect(x: 90, y: 378, width: 900, height: 900)

    /// 動かない部分（問いかけ・紙・文字数）。1回だけ描いて使いまわす。
    static func backdrop(letters: Int, language: Language) -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        let gray = UIColor(white: 0.79, alpha: 1)
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setFill()
            UIBezierPath(roundedRect: paper, cornerRadius: 66).fill()
            center(language.filmQuestion, baseline: 309, font: .systemFont(ofSize: 93, weight: .bold), color: .white)
            let count = CGFloat(max(letters, 1)), gap: CGFloat = 15
            let side = min(96, (paper.width - gap * (count - 1)) / count)
            let left = (size.width - side * count - gap * (count - 1)) / 2
            UIColor.white.setStroke()
            for i in 0..<max(letters, 1) {
                let box = UIBezierPath(roundedRect: CGRect(x: left + CGFloat(i) * (side + gap), y: 1335, width: side, height: side), cornerRadius: side * 0.28)
                box.lineWidth = 4.5
                box.stroke()
            }
            center(language.letters(letters), baseline: 1503, font: .systemFont(ofSize: 42, weight: .semibold), color: gray)
            center("Nolift", baseline: 1626, font: .systemFont(ofSize: 75, weight: .bold), color: .white)
            center("nolift.pages.dev", baseline: 1686, font: .systemFont(ofSize: 39, weight: .medium), color: gray)
        }.cgImage
    }

    private static func center(_ text: String, baseline: CGFloat, font: UIFont, color: UIColor) {
        let line = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        // 日本語の字は別の書体に替わるので、行の高さではなく基準線でそろえる
        line.draw(with: CGRect(x: (size.width - line.size().width) / 2, y: baseline, width: 0, height: 0), options: [], context: nil)
    }

    private static func draw(_ points: [Point], fraction: Double, over background: CGImage?, into buffer: CVPixelBuffer) throws {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: Int(size.width), height: Int(size.height),
                                      bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
              let background, let line = Line.path(points, fraction: fraction, in: paper.size) else { throw Failure.buffer }
        context.draw(background, in: CGRect(origin: .zero, size: size))
        // 画面と同じ「左上が原点」にそろえてから、紙の中だけに描く
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        context.addPath(CGPath(roundedRect: paper, cornerWidth: 66, cornerHeight: 66, transform: nil))
        context.clip()
        context.translateBy(x: paper.minX, y: paper.minY)
        let black = CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setStrokeColor(black)
        if fraction > 0 {
            context.setLineWidth(12 * line.scale)
            context.addPath(line.path)
            context.strokePath()
        }
        let r = 13 * line.scale
        let pen = CGRect(x: line.tip.x - r, y: line.tip.y - r, width: r * 2, height: r * 2)
        context.setFillColor(white)
        context.fillEllipse(in: pen)
        context.setLineWidth(5 * line.scale)
        context.strokeEllipse(in: pen)
    }
}
