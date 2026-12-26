// Draw two keycaps and the arrows at each native icon size.
import AppKit

func drawIcon(_ size: Int) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
    let s = CGFloat(size)/1024
    ctx.scaleBy(x: s, y: s)
    func color(_ rgb: Int, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8) & 255)/255,
                blue: CGFloat(rgb & 255)/255, alpha: alpha)
    }
    func plate(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat,
               _ radius: CGFloat, _ top: Int, _ bottom: Int) {
        let rect = CGRect(x: x, y: y, width: width, height: height)
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -15*s), blur: 20*s, color: color(0x001931,alpha: 0.26))
        ctx.addPath(path)
        ctx.setFillColor(color(bottom))
        ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: [color(top),color(bottom)] as CFArray, locations: [0,1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0,y: rect.maxY), end: CGPoint(x: 0,y: y), options: [])
        ctx.addPath(path)
        ctx.setStrokeColor(color(0xffffff, alpha: 0.32))
        ctx.setLineWidth(10)
        ctx.strokePath()
        ctx.restoreGState()
    }
    plate(100, 100, 824, 824, 190, 0x3f9eff, 0x2045d6)
    plate(227, 548, 570, 230, 72, 0xffffff, 0xe9f1ff)
    plate(227, 246, 570, 230, 72, 0xddfbff, 0x92e4ff)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(46)
    ctx.setStrokeColor(color(0x1e4dc7))
    for _ in 0..<2 {
        ctx.move(to: CGPoint(x: 366, y: 663))
        ctx.addLine(to: CGPoint(x: 658, y: 663))
        ctx.move(to: CGPoint(x: 596, y: 725))
        ctx.addLine(to: CGPoint(x: 658, y: 663))
        ctx.addLine(to: CGPoint(x: 596, y: 601))
        ctx.strokePath()
        ctx.translateBy(x: 1024, y: 1024)
        ctx.rotate(by: .pi)
    }
    return bitmap.representation(using: .png, properties: [:])!
}
// ICNS consists of big-endian length-prefixed chunks containing PNG data.
func chunk(_ code: String, _ payload: Data) -> Data {
    var result = Data(code.utf8)
    var length = UInt32(payload.count + 8).bigEndian
    withUnsafeBytes(of: &length) { result.append(contentsOf: $0) }
    result.append(payload)
    return result
}
let icons = [("icp4", 16), ("ic11", 32), ("icp5", 32), ("ic12", 64),
             ("ic07", 128), ("ic13", 256), ("ic08", 256), ("ic14", 512),
             ("ic09", 512), ("ic10", 1024)]
var data = Data()
for (code, size) in icons { data.append(chunk(code, drawIcon(size))) }
try chunk("icns", data).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
