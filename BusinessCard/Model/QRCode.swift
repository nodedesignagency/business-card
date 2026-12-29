import CoreGraphics
import CoreImage.CIFilterBuiltins

/// A QR code as a grid of modules, so it can be drawn and animated as vector shapes.
struct QRCode: Equatable, Sendable {
    let size: Int
    private let modules: [Bool]

    subscript(row: Int, column: Int) -> Bool { modules[row * size + column] }

    init?(_ text: String) {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "L"
        guard let output = filter.outputImage,
              let image = CIContext().createCGImage(output, from: output.extent)
        else { return nil }

        // One grey byte per module, top row first.
        let side = image.width
        var pixels = [UInt8](repeating: 255, count: side * side)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side,
                bitsPerComponent: 8, bytesPerRow: side,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }

        // Core Image adds a quiet zone. The card draws its own, so trim to the finder patterns.
        let dark = pixels.map { $0 < 128 }
        guard let first = dark.firstIndex(of: true) else { return nil }
        let margin = first / side
        size = side - margin * 2
        guard size > 0 else { return nil }
        modules = (margin..<side - margin).flatMap { row in
            dark[(row * side + margin)..<(row * side + side - margin)]
        }
    }
}
