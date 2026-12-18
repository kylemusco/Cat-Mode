import Foundation
import ImageIO
import CoreGraphics

@main struct MakeIcon {
    static func main() {
        let output = URL(fileURLWithPath: CommandLine.arguments[1])
        let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
        for points in [16, 32, 128, 256, 512] {
            for scale in 1...2 {
                let size = points * scale
                let g = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                g.translateBy(x: 0, y: CGFloat(size))
                g.scaleBy(x: CGFloat(size) / 256, y: -CGFloat(size) / 256)
                let plate = CGPath(roundedRect: CGRect(x: 24, y: 24, width: 208, height: 208),
                                   cornerWidth: 48, cornerHeight: 48, transform: nil)
                g.saveGState()
                g.setShadow(offset: CGSize(width: 0, height: -Double(size) / 72), blur: CGFloat(size) / 50,
                            color: CGColor(gray: 0, alpha: 0.26))
                g.addPath(plate)
                g.fillPath()
                g.restoreGState()
                g.addPath(plate)
                g.clip()
                let glow: [CGFloat] = [0.12, 0.38, 0.44, 1, 0.06, 0.16, 0.24, 1]
                let gradient = CGGradient(colorSpace: rgb, colorComponents: glow, locations: nil, count: 2)!
                g.drawLinearGradient(gradient, start: CGPoint(x: 95, y: 24),
                                     end: CGPoint(x: 140, y: 232), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                g.translateBy(x: 8, y: 56)
                Artwork.cat(in: g, asleep: true)
                let name = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
                let url = output.appendingPathComponent(name)
                let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
                CGImageDestinationAddImage(dest, g.makeImage()!, nil)
                precondition(CGImageDestinationFinalize(dest))
            }
        }
    }
}
