// Renders Resources/AppIcon.icns and docs/icon.png. Run from the project root: swift Tools/MakeIcon.swift
//
// Liquid Glass look: a day-to-night sky, a frosted glass globe that doubles as a clock face,
// and a small glass sun bubble resting on its edge.
import AppKit

let space = CGColorSpace(name: CGColorSpace.sRGB)!
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [r, g, b, a])!
}
func white(_ a: CGFloat) -> CGColor { rgb(1, 1, 1, a) }
func gradient(_ colors: [CGColor], _ locations: [CGFloat]? = nil) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations)!
}
func circle(_ c: CGPoint, _ r: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2), transform: nil)
}

/// A glass shape: soft shadow, frosted fill, a lens rim that brightens towards the edge,
/// a specular highlight on top and a light-catching rim that is bright at the top and bottom.
func glass(_ ctx: CGContext, _ path: CGPath, bounds b: CGRect, u: CGFloat, tint: CGColor? = nil) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -16 * u), blur: 44 * u, color: rgb(0.05, 0.02, 0.25, 0.38))
    ctx.addPath(path)
    ctx.setFillColor(white(0.10))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    // Frosted body, lighter at the top.
    ctx.drawLinearGradient(gradient([white(0.34), white(0.10)]),
                           start: CGPoint(x: b.midX, y: b.maxY), end: CGPoint(x: b.midX, y: b.minY), options: [])
    if let tint {
        ctx.setFillColor(tint)
        ctx.fill(b)
    }
    // Lens: the edge of thick glass bends more light, so it glows.
    let r = max(b.width, b.height) / 2
    ctx.drawRadialGradient(gradient([white(0), white(0), white(0.22)], [0, 0.72, 1]),
                           startCenter: CGPoint(x: b.midX, y: b.midY - r * 0.06), startRadius: 0,
                           endCenter: CGPoint(x: b.midX, y: b.midY - r * 0.06), endRadius: r, options: [.drawsAfterEndLocation])
    // Caustic: light that passed through the glass pools along the bottom edge.
    let caustic = CGRect(x: b.minX + b.width * 0.18, y: b.minY - b.height * 0.02, width: b.width * 0.64, height: b.height * 0.30)
    ctx.saveGState()
    ctx.addPath(CGPath(ellipseIn: caustic, transform: nil))
    ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.0), white(0.22)]),
                           start: CGPoint(x: caustic.midX, y: caustic.maxY), end: CGPoint(x: caustic.midX, y: caustic.minY), options: [])
    ctx.restoreGState()
    // Specular highlight across the top.
    let spec = CGRect(x: b.minX + b.width * 0.12, y: b.midY + b.height * 0.06, width: b.width * 0.76, height: b.height * 0.46)
    ctx.addPath(CGPath(ellipseIn: spec, transform: nil))
    ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.50), white(0.0)]),
                           start: CGPoint(x: spec.midX, y: spec.maxY), end: CGPoint(x: spec.midX, y: spec.minY), options: [])
    ctx.restoreGState()

    // Rim light: stroke clipped and filled with a gradient.
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setLineWidth(5.5 * u)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.95), white(0.18), white(0.12), white(0.55)], [0, 0.45, 0.6, 1]),
                           start: CGPoint(x: b.minX, y: b.maxY), end: CGPoint(x: b.maxX, y: b.minY), options: [])
    ctx.restoreGState()
}

func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let u = s / 1024
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high

    // macOS icon grid: 824pt body on a 1024 canvas.
    let inset = 100 * u, side = 824 * u
    let rect = CGRect(x: inset, y: inset, width: side, height: side)
    let body = CGPath(roundedRect: rect, cornerWidth: side * 0.225, cornerHeight: side * 0.225, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * u), blur: 26 * u, color: rgb(0, 0, 0, 0.32))
    ctx.addPath(body)
    ctx.setFillColor(rgb(0.2, 0.2, 0.5))
    ctx.fillPath()
    ctx.restoreGState()

    let globeCenter = CGPoint(x: 500 * u, y: 486 * u)
    let globeR = 262 * u
    let sunCenter = CGPoint(x: 726 * u, y: 728 * u)
    let sunR = 104 * u

    // Sky: bright day in the top left, through dusk, to night in the bottom right.
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    ctx.drawLinearGradient(gradient([rgb(0.40, 0.93, 0.96), rgb(0.27, 0.60, 1.00), rgb(0.42, 0.30, 0.95), rgb(0.15, 0.09, 0.40)],
                                    [0, 0.36, 0.70, 1]),
                           start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    // Warm sunlight spilling from behind the sun bubble.
    ctx.drawRadialGradient(gradient([rgb(1.0, 0.86, 0.52, 0.75), rgb(1.0, 0.55, 0.55, 0.25), rgb(1.0, 0.5, 0.6, 0)], [0, 0.45, 1]),
                           startCenter: sunCenter, startRadius: 0, endCenter: sunCenter, endRadius: 360 * u, options: [])
    // A few stars on the night side.
    let stars: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (190, 236, 5, 0.85), (252, 172, 3.5, 0.6), (160, 330, 3, 0.5),
        (842, 300, 4.5, 0.8), (880, 214, 3, 0.55), (800, 168, 5.5, 0.9), (870, 400, 2.5, 0.45),
    ]
    for (x, y, r, a) in stars {
        ctx.setShadow(offset: .zero, blur: r * 3 * u, color: white(a))
        ctx.addPath(circle(CGPoint(x: x * u, y: y * u), r * u))
        ctx.setFillColor(white(a))
        ctx.fillPath()
    }
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    // Glassy sheen over the top of the tile.
    ctx.drawLinearGradient(gradient([white(0.30), white(0)]),
                           start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.midY + side * 0.05), options: [])
    ctx.restoreGState()

    // The glass globe.
    let globeBounds = CGRect(x: globeCenter.x - globeR, y: globeCenter.y - globeR, width: globeR * 2, height: globeR * 2)
    glass(ctx, circle(globeCenter, globeR), bounds: globeBounds, u: u)

    // Meridians and parallels, faint, inside the glass.
    ctx.saveGState()
    let inner = globeR * 0.80
    ctx.addPath(circle(globeCenter, inner))
    ctx.clip()
    ctx.setStrokeColor(white(0.22))
    ctx.setLineWidth(3 * u)
    for f in [1.0, 0.58, 0.2] as [CGFloat] {
        ctx.addEllipse(in: CGRect(x: globeCenter.x - inner * f, y: globeCenter.y - inner, width: inner * 2 * f, height: inner * 2))
    }
    for f in [0.0, 0.5, -0.5] as [CGFloat] {
        let y = globeCenter.y + inner * f
        let half = sqrt(max(0, inner * inner - (inner * f) * (inner * f)))
        ctx.move(to: CGPoint(x: globeCenter.x - half, y: y))
        ctx.addLine(to: CGPoint(x: globeCenter.x + half, y: y))
    }
    ctx.strokePath()
    ctx.restoreGState()
    ctx.setStrokeColor(white(0.34))
    ctx.setLineWidth(3 * u)
    ctx.addPath(circle(globeCenter, inner))
    ctx.strokePath()

    // Hour marks, longer at 12, 3, 6 and 9, between the globe and the glass edge.
    for i in 0..<12 {
        let angle = CGFloat(i) * .pi / 6
        let main = i % 3 == 0
        let r0 = globeR * (main ? 0.855 : 0.875), r1 = globeR * 0.935
        ctx.move(to: CGPoint(x: globeCenter.x + sin(angle) * r0, y: globeCenter.y + cos(angle) * r0))
        ctx.addLine(to: CGPoint(x: globeCenter.x + sin(angle) * r1, y: globeCenter.y + cos(angle) * r1))
        ctx.setStrokeColor(white(main ? 0.95 : 0.5))
        ctx.setLineWidth((main ? 9 : 5) * u)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }

    // Hands at 10:08, with a warm second hand.
    func hand(_ angleDeg: CGFloat, length: CGFloat, width: CGFloat, color: CGColor, tail: CGFloat = 0) {
        let a = angleDeg * .pi / 180
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -5 * u), blur: 12 * u, color: rgb(0.05, 0.0, 0.3, 0.35))
        ctx.move(to: CGPoint(x: globeCenter.x - sin(a) * tail, y: globeCenter.y - cos(a) * tail))
        ctx.addLine(to: CGPoint(x: globeCenter.x + sin(a) * length, y: globeCenter.y + cos(a) * length))
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }
    hand(-56, length: globeR * 0.46, width: 24 * u, color: white(1))
    hand(48, length: globeR * 0.70, width: 16 * u, color: white(1))
    hand(205, length: globeR * 0.74, width: 6 * u, color: rgb(1.0, 0.62, 0.32), tail: globeR * 0.16)
    ctx.setShadow(offset: CGSize(width: 0, height: -3 * u), blur: 8 * u, color: rgb(0, 0, 0.3, 0.3))
    ctx.addPath(circle(globeCenter, 20 * u))
    ctx.setFillColor(white(1))
    ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.addPath(circle(globeCenter, 8.5 * u))
    ctx.setFillColor(rgb(1.0, 0.62, 0.32))
    ctx.fillPath()

    // The glass sun bubble, with a warm tint and a glowing sun inside.
    let sunBounds = CGRect(x: sunCenter.x - sunR, y: sunCenter.y - sunR, width: sunR * 2, height: sunR * 2)
    glass(ctx, circle(sunCenter, sunR), bounds: sunBounds, u: u, tint: rgb(1.0, 0.75, 0.40, 0.18))
    let config = NSImage.SymbolConfiguration(pointSize: sunR * 0.95, weight: .semibold)
        .applying(.init(paletteColors: [NSColor(srgbRed: 1.0, green: 0.93, blue: 0.62, alpha: 1)]))
    if let sun = NSImage(systemSymbolName: "sun.max.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        ctx.setShadow(offset: .zero, blur: 22 * u, color: rgb(1.0, 0.78, 0.35, 0.95))
        let g = sun.size
        sun.draw(in: NSRect(x: sunCenter.x - g.width / 2, y: sunCenter.y - g.height / 2, width: g.width, height: g.height))
        NSGraphicsContext.restoreGraphicsState()
    }

    // Fine rim light around the whole tile.
    ctx.saveGState()
    ctx.addPath(body)
    ctx.setLineWidth(3 * u)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.65), white(0.08), white(0.25)], [0, 0.6, 1]),
                           start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    ctx.restoreGState()

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

let iconset = URL(fileURLWithPath: "Resources/AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
let sizes: [(Int, String)] = [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"),
                              (128, "128x128"), (256, "128x128@2x"), (256, "256x256"), (512, "256x256@2x"),
                              (512, "512x512"), (1024, "512x512@2x")]
for (px, name) in sizes {
    try! render(px).write(to: iconset.appendingPathComponent("icon_\(name).png"))
}
try? FileManager.default.createDirectory(at: URL(fileURLWithPath: "docs"), withIntermediateDirectories: true)
try! render(1024).write(to: URL(fileURLWithPath: "docs/icon.png"))
print("wrote \(iconset.path) and docs/icon.png")
