import AppKit

let outputPath = CommandLine.arguments[1]
let glyph = "မ" as NSString
let image = NSImage(size: NSSize(width: 16, height: 16))
for pixelSide in [16, 32] {
    guard let representation = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixelSide, pixelsHigh: pixelSide, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { exit(1) }
    representation.size = NSSize(width: 16, height: 16)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: representation)
    let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: NSColor.black]
    let glyphSize = glyph.size(withAttributes: attributes)
    glyph.draw(at: NSPoint(x: (16 - glyphSize.width) / 2, y: (16 - glyphSize.height) / 2), withAttributes: attributes)
    NSGraphicsContext.restoreGraphicsState()
    image.addRepresentation(representation)
}
guard let tiff = image.tiffRepresentation else { exit(1) }
try tiff.write(to: URL(fileURLWithPath: outputPath))
