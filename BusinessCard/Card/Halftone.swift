import CoreImage.CIFilterBuiltins
import UIKit

/// Turns a cut-out photo into a one-ink halftone, the way it would go on press:
/// sharpen, set the tone, screen it into dots, and keep only the dots.
enum Halftone {
    /// Dot spacing in pixels of the source photo.
    private static let pitch: Float = 6.4

    /// A black image whose opacity is the ink, ready to be tinted. `nil` if the photo can't be read.
    static func plate(from photo: UIImage?) -> UIImage? {
        guard let source = photo?.cgImage else { return nil }
        // Working in display values rather than linear light keeps the tones where the eye expects them.
        let context = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
        let cutout = CIImage(cgImage: source, options: [.colorSpace: NSNull()])
        let extent = cutout.extent

        let onPaper = cutout.composited(over: CIImage(color: .white).cropped(to: extent))

        let grey = CIFilter.colorControls()
        grey.inputImage = onPaper
        grey.saturation = 0

        let crisp = CIFilter.unsharpMask()
        crisp.inputImage = grey.outputImage?.clampedToExtent()
        crisp.radius = 22
        crisp.intensity = 0.55

        // Black point at 6%, white at 86%.
        let levels = CIFilter.colorMatrix()
        levels.inputImage = crisp.outputImage
        levels.rVector = CIVector(x: 1.25, y: 0, z: 0, w: 0)
        levels.gVector = CIVector(x: 0, y: 1.25, z: 0, w: 0)
        levels.bVector = CIVector(x: 0, y: 0, z: 1.25, w: 0)
        levels.biasVector = CIVector(x: -0.075, y: -0.075, z: -0.075, w: 0)

        let clamp = CIFilter.colorClamp()
        clamp.inputImage = levels.outputImage

        let gamma = CIFilter.gammaAdjust()
        gamma.inputImage = clamp.outputImage
        gamma.power = 0.78

        // Darker towards the bottom, so the surname stays readable over light clothes.
        let shade = CIFilter.linearGradient()
        shade.point0 = CGPoint(x: 0, y: extent.height * 0.58)
        shade.color0 = .white
        shade.point1 = CGPoint(x: 0, y: extent.height * 0.18)
        shade.color1 = CIColor(red: 0.58, green: 0.58, blue: 0.58)

        let shaded = CIFilter.multiplyCompositing()
        shaded.inputImage = gamma.outputImage
        shaded.backgroundImage = shade.outputImage

        let screen = CIFilter.dotScreen()
        screen.inputImage = shaded.outputImage
        screen.center = CGPoint(x: extent.midX, y: extent.midY)
        screen.angle = .pi / 4
        screen.width = pitch
        screen.sharpness = 0.86

        let inverted = CIFilter.colorInvert()
        inverted.inputImage = screen.outputImage

        let dots = CIFilter.maskToAlpha()
        dots.inputImage = inverted.outputImage

        let ink = CIFilter.sourceInCompositing()
        ink.inputImage = dots.outputImage
        ink.backgroundImage = cutout

        guard let output = ink.outputImage?.cropped(to: extent),
              let plate = context.createCGImage(output, from: extent, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        else { return nil }
        return UIImage(cgImage: plate).withRenderingMode(.alwaysTemplate)
    }
}
