// Pone un ícono a una carpeta o disco montado.
// Uso: xcrun swift icono_volumen.swift icono.icns /Volumes/Limpiecito
import AppKit

let args = CommandLine.arguments
guard args.count >= 3, let img = NSImage(contentsOfFile: args[1]) else {
    print("Uso: icono_volumen.swift icono.icns carpeta")
    exit(1)
}
if NSWorkspace.shared.setIcon(img, forFile: args[2], options: []) {
    print("Ícono del disco listo.")
} else {
    print("No pude poner el ícono del disco.")
    exit(1)
}
