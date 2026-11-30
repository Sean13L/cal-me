// Renders an SVG to a transparent PNG: swift scripts/render-svg.swift in.svg out.png <size> [--trim]
// --trim crops to the opaque pixels (plus a small margin) before scaling to <size> on the long side.
import AppKit

let a = CommandLine.arguments
guard a.count >= 4, let size = Int(a[3]), let svg = NSImage(contentsOf: URL(fileURLWithPath: a[1])) else {
    fatalError("usage: render-svg.swift in.svg out.png <size> [--trim]")
}

func draw(_ img: NSImage, px: Int, from src: NSRect? = nil, into dst: NSSize? = nil) -> NSBitmapImageRep {
    let w = Int(dst?.width ?? CGFloat(px)), h = Int(dst?.height ?? CGFloat(px))
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.clear.set(); NSRect(x: 0, y: 0, width: w, height: h).fill()  // transparent, never white
    img.draw(in: NSRect(x: 0, y: 0, width: w, height: h), from: src ?? .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

var rep = draw(svg, px: 1024)
if a.contains("--trim") {
    // Opaque bounds, in bitmap rows (top-down); flip to image coords (bottom-up) for the crop.
    var minX = 1024, minY = 1024, maxX = 0, maxY = 0
    for y in 0..<1024 { for x in 0..<1024 where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.02 {
        minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
    } }
    precondition(maxX > minX, "nothing opaque to trim to")
    let pad = 8, side = max(maxX - minX, maxY - minY) + 2 * pad
    let cx = (minX + maxX) / 2, cy = (minY + maxY) / 2
    let full = NSImage(size: NSSize(width: 1024, height: 1024)); full.addRepresentation(rep)
    let crop = NSRect(x: cx - side / 2, y: 1024 - cy - side / 2, width: side, height: side)
    rep = draw(full, px: size, from: crop)
} else if size != 1024 {
    rep = draw(svg, px: size)
}
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
