import AppKit

// Export every macOS iconset representation directly from the transparent master.
let url = URL(fileURLWithPath: "Assets/YinLan.png")
guard let source = NSImage(contentsOf: url) else { fatalError("Cannot read YinLan.png") }
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:pixels, pixelsHigh:pixels,
            bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false,
            colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        NSGraphicsContext.current?.imageInterpolation = .high
        source.draw(in:NSRect(x:0,y:0,width:pixels,height:pixels),from:.zero,operation:.copy,fraction:1)
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        let path = ".build/YinLan.iconset/icon_\(points)x\(points)\(suffix).png"
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
    }
}
