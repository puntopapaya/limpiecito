// Genera el logotipo "Limpiecito" como imagen (negro sobre transparente) con la fuente indicada.
// Uso: xcrun swift logotipo.swift /ruta/fuente.otf salida.png
import AppKit
import CoreText

let args = CommandLine.arguments
guard args.count >= 3 else {
    print("Uso: logotipo.swift fuente.otf salida.png")
    exit(1)
}
let fontURL = URL(fileURLWithPath: args[1]) as CFURL
let outPath = args[2]

CTFontManagerRegisterFontsForURL(fontURL, .process, nil)
guard let descs = CTFontManagerCreateFontDescriptorsFromURL(fontURL) as? [CTFontDescriptor],
      let desc = descs.first else {
    print("No pude leer la fuente: \(args[1])")
    exit(1)
}

let pointSize: CGFloat = 140
let font = CTFontCreateWithFontDescriptor(desc, pointSize, nil) as NSFont
let text = NSAttributedString(string: "Limpiecito",
                              attributes: [.font: font, .foregroundColor: NSColor.black])

// Medir el dibujo real (las itálicas se salen de la caja tipográfica)
let line = CTLineCreateWithAttributedString(text)
let glyphBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
let pad: CGFloat = 6
let width = Int(ceil(glyphBounds.width + pad * 2))
let height = Int(ceil(glyphBounds.height + pad * 2))

guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
      let ctx = NSGraphicsContext(bitmapImageRep: rep) else {
    print("No pude crear la imagen.")
    exit(1)
}
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = ctx
let cg = ctx.cgContext
cg.textPosition = CGPoint(x: pad - glyphBounds.minX, y: pad - glyphBounds.minY)
CTLineDraw(line, cg)
NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
do {
    try png.write(to: URL(fileURLWithPath: outPath))
    print("Logotipo listo: \(width)x\(height)")
} catch {
    print("No pude guardar el logotipo: \(error)")
    exit(1)
}
