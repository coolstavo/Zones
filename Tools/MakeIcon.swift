// Renders Resources/AppIcon.icns and docs/icon.png. Run from the project root: swift Tools/MakeIcon.swift
//
// A deep midnight tile lit by soft, low glows (no rainbow gradient), and one focal object:
// a glass planet lit from the top left, day fading into night with city lights on the dark side,
// with clock hands floating on the glass.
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

/// Same pseudo-random numbers at every size, so every icon size has the same city lights and grain.
struct Seeded {
    var state: UInt64
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 1_000_000) / 1_000_000
    }
}

func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let u = s / 1024
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    let detailed = px >= 128

    // macOS icon grid: 824pt body on a 1024 canvas.
    let inset = 100 * u, side = 824 * u
    let rect = CGRect(x: inset, y: inset, width: side, height: side)
    let body = CGPath(roundedRect: rect, cornerWidth: side * 0.225, cornerHeight: side * 0.225, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12 * u), blur: 30 * u, color: rgb(0, 0, 0.05, 0.45))
    ctx.addPath(body)
    ctx.setFillColor(rgb(0.05, 0.07, 0.18))
    ctx.fillPath()
    ctx.restoreGState()

    // MARK: Tile: midnight base with two soft glows, then fine grain so it never bands.
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    ctx.drawLinearGradient(gradient([rgb(0.11, 0.17, 0.38), rgb(0.05, 0.07, 0.19), rgb(0.03, 0.04, 0.12)], [0, 0.6, 1]),
                           start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY), options: [])
    let glowA = CGPoint(x: 250 * u, y: 860 * u)
    ctx.drawRadialGradient(gradient([rgb(0.30, 0.62, 1.0, 0.55), rgb(0.30, 0.62, 1.0, 0)]),
                           startCenter: glowA, startRadius: 0, endCenter: glowA, endRadius: 620 * u, options: [])
    let glowB = CGPoint(x: 900 * u, y: 120 * u)
    ctx.drawRadialGradient(gradient([rgb(0.42, 0.28, 0.95, 0.40), rgb(0.42, 0.28, 0.95, 0)]),
                           startCenter: glowB, startRadius: 0, endCenter: glowB, endRadius: 520 * u, options: [])
    if detailed {
        var rnd = Seeded(state: 7)
        var light: [CGRect] = [], dark: [CGRect] = []
        let dot = max(1, s / 1024)
        for _ in 0..<(px * px / 36) {
            let r = CGRect(x: rnd.next() * s, y: rnd.next() * s, width: dot, height: dot)
            if rnd.next() > 0.5 { light.append(r) } else { dark.append(r) }
        }
        ctx.setFillColor(white(0.035)); ctx.fill(light)
        ctx.setFillColor(rgb(0, 0, 0, 0.05)); ctx.fill(dark)
    }
    ctx.restoreGState()

    // MARK: Planet
    let c = CGPoint(x: 512 * u, y: 498 * u)
    let R = 292 * u
    let planet = circle(c, R)
    let sun = CGPoint(x: c.x - R * 0.45, y: c.y + R * 0.5)

    // Atmosphere: a cool halo around the planet and its shadow on the tile.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -22 * u), blur: 60 * u, color: rgb(0, 0.01, 0.08, 0.7))
    ctx.addPath(planet); ctx.setFillColor(rgb(0.05, 0.08, 0.22)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 46 * u, color: rgb(0.35, 0.70, 1.0, 0.55))
    ctx.addPath(circle(c, R)); ctx.setStrokeColor(rgb(0.45, 0.75, 1.0, 0.6)); ctx.setLineWidth(3 * u); ctx.strokePath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(planet)
    ctx.clip()
    // Lit sphere: day near the light, through blue dusk, to night.
    ctx.drawRadialGradient(gradient([rgb(0.80, 0.94, 1.0), rgb(0.36, 0.68, 1.0), rgb(0.16, 0.30, 0.78),
                                     rgb(0.07, 0.10, 0.32), rgb(0.04, 0.05, 0.16)], [0, 0.22, 0.5, 0.78, 1]),
                           startCenter: sun, startRadius: 0, endCenter: sun, endRadius: R * 1.75, options: [.drawsAfterEndLocation])
    // Faint meridians and parallels.
    ctx.setStrokeColor(white(0.11))
    ctx.setLineWidth(2.6 * u)
    for f in [1.0, 0.62, 0.24] as [CGFloat] {
        ctx.addEllipse(in: CGRect(x: c.x - R * f, y: c.y - R, width: R * 2 * f, height: R * 2))
    }
    for f in [0.0, 0.5, -0.5] as [CGFloat] {
        let half = sqrt(R * R - (R * f) * (R * f))
        ctx.move(to: CGPoint(x: c.x - half, y: c.y + R * f))
        ctx.addLine(to: CGPoint(x: c.x + half, y: c.y + R * f))
    }
    ctx.strokePath()
    // City lights on the night side.
    if detailed {
        var rnd = Seeded(state: 42)
        ctx.setShadow(offset: .zero, blur: 6 * u, color: rgb(1.0, 0.75, 0.40, 0.9))
        for _ in 0..<420 {
            let p = CGPoint(x: c.x + (rnd.next() * 2 - 1) * R, y: c.y + (rnd.next() * 2 - 1) * R)
            let fromSun = hypot(p.x - sun.x, p.y - sun.y) / R
            let fromCenter = hypot(p.x - c.x, p.y - c.y) / R
            let size = (1.2 + rnd.next() * 2.6) * u
            guard fromSun > 1.15, fromCenter < 0.93, rnd.next() > 0.35 else { continue }
            ctx.addPath(circle(p, size))
            ctx.setFillColor(rgb(1.0, 0.82, 0.52, 0.55 + rnd.next() * 0.4))
            ctx.fillPath()
        }
        ctx.setShadow(offset: .zero, blur: 0, color: nil)
    }
    // Glass: the edge bends light (lens ring), a caustic pools at the bottom, a highlight sits on top.
    ctx.drawRadialGradient(gradient([white(0), white(0), white(0.20)], [0, 0.8, 1]),
                           startCenter: c, startRadius: 0, endCenter: c, endRadius: R, options: [])
    // Soft elliptical glows (a scaled radial gradient), so neither has a hard edge.
    func ellipseGlow(_ center: CGPoint, rx: CGFloat, ry: CGFloat, _ colors: [CGColor], _ locations: [CGFloat]) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: 1, y: ry / rx)
        ctx.drawRadialGradient(gradient(colors, locations), startCenter: .zero, startRadius: 0,
                               endCenter: .zero, endRadius: rx, options: [])
        ctx.restoreGState()
    }
    ellipseGlow(CGPoint(x: c.x, y: c.y - R * 0.92), rx: R * 0.62, ry: R * 0.26,
                [rgb(0.55, 0.85, 1.0, 0.42), rgb(0.55, 0.85, 1.0, 0.12), rgb(0.55, 0.85, 1.0, 0)], [0, 0.5, 1])
    ellipseGlow(CGPoint(x: c.x - R * 0.12, y: c.y + R * 0.62), rx: R * 0.66, ry: R * 0.34,
                [white(0.50), white(0.18), white(0)], [0, 0.55, 1])
    // A small hot spot where the light source reflects.
    ellipseGlow(CGPoint(x: c.x - R * 0.42, y: c.y + R * 0.66), rx: R * 0.13, ry: R * 0.08,
                [white(0.85), white(0)], [0, 1])
    ctx.restoreGState()

    // Rim light, bright where the light hits and again at the far edge.
    ctx.saveGState()
    ctx.addPath(planet); ctx.setLineWidth(4 * u); ctx.replacePathWithStrokedPath(); ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.95), white(0.25), white(0.06), white(0.45)], [0, 0.4, 0.65, 1]),
                           start: CGPoint(x: c.x - R, y: c.y + R), end: CGPoint(x: c.x + R, y: c.y - R), options: [])
    ctx.restoreGState()

    // MARK: Clock: four marks and hands at 10:08, floating on the glass.
    for i in 0..<4 {
        let a = CGFloat(i) * .pi / 2
        let r0 = R * 0.76, r1 = R * 0.87
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3 * u), blur: 8 * u, color: rgb(0, 0.02, 0.15, 0.45))
        ctx.move(to: CGPoint(x: c.x + sin(a) * r0, y: c.y + cos(a) * r0))
        ctx.addLine(to: CGPoint(x: c.x + sin(a) * r1, y: c.y + cos(a) * r1))
        ctx.setStrokeColor(white(0.92)); ctx.setLineWidth(11 * u); ctx.setLineCap(.round); ctx.strokePath()
        ctx.restoreGState()
    }
    func hand(_ deg: CGFloat, _ length: CGFloat, _ width: CGFloat, _ color: CGColor, tail: CGFloat = 0) {
        let a = deg * .pi / 180
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 4 * u, height: -10 * u), blur: 16 * u, color: rgb(0, 0.02, 0.15, 0.55))
        ctx.move(to: CGPoint(x: c.x - sin(a) * tail, y: c.y - cos(a) * tail))
        ctx.addLine(to: CGPoint(x: c.x + sin(a) * length, y: c.y + cos(a) * length))
        ctx.setStrokeColor(color); ctx.setLineWidth(width); ctx.setLineCap(.round); ctx.strokePath()
        ctx.restoreGState()
    }
    let amber = rgb(1.0, 0.66, 0.30)
    hand(-56, R * 0.44, 28 * u, white(1))
    hand(48, R * 0.66, 19 * u, white(1))
    if detailed { hand(208, R * 0.70, 6 * u, amber, tail: R * 0.15) }
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -4 * u), blur: 10 * u, color: rgb(0, 0.02, 0.15, 0.5))
    ctx.addPath(circle(c, 22 * u)); ctx.setFillColor(white(1)); ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(circle(c, 9 * u)); ctx.setFillColor(amber); ctx.fillPath()

    // MARK: Tile edge: a thin bevel, lit along the top.
    ctx.saveGState()
    ctx.addPath(body); ctx.setLineWidth(3 * u); ctx.replacePathWithStrokedPath(); ctx.clip()
    ctx.drawLinearGradient(gradient([white(0.45), white(0.06), white(0.12)], [0, 0.5, 1]),
                           start: CGPoint(x: rect.midX, y: rect.maxY), end: CGPoint(x: rect.midX, y: rect.minY), options: [])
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
