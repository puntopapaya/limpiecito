#!/bin/bash
# Construye Limpiecito.app y la empaqueta en dist/Limpiecito.dmg, con fondo, acceso a Aplicaciones e instrucciones.
cd "$(dirname "$0")" || exit 1
pausa() { read -n 1 -s -r -p "Presiona una tecla para cerrar..."; echo; }

NOMBRE="Limpiecito"
PDF="Fuente/instalacion/Instrucciones.pdf"

bash ./construir.command --sin-abrir || { echo "La app no se pudo construir."; pausa; exit 1; }

echo ""
echo "== Armando el instalador =="

STAGE="build/dmg"
rm -rf "$STAGE"
mkdir -p "$STAGE/.fondo" dist
ditto "$NOMBRE.app" "$STAGE/$NOMBRE.app"
ln -s /Applications "$STAGE/Aplicaciones"
[ -f "$PDF" ] && cp "$PDF" "$STAGE/Instrucciones.pdf"

# Fondo de la ventana
LOGO=""
[ -f build/logotipo.png ] && LOGO="build/logotipo.png"
if xcrun swift Fuente/herramientas/fondo_dmg.swift "$STAGE/.fondo/fondo.png" "$STAGE/.fondo/fondo@2x.png" $LOGO >/dev/null 2>build/registro-fondo.txt; then
  tiffutil -cathidpicheck "$STAGE/.fondo/fondo.png" "$STAGE/.fondo/fondo@2x.png" -out "$STAGE/.fondo/fondo.tiff" >/dev/null 2>&1
  rm -f "$STAGE/.fondo/fondo.png" "$STAGE/.fondo/fondo@2x.png"
else
  echo "Aviso: no pude dibujar el fondo; el instalador quedará sin fondo."
fi

# Si quedó montado un instalador anterior, lo desmonto
for v in "/Volumes/$NOMBRE" "/Volumes/$NOMBRE "*; do
  [ -d "$v" ] && hdiutil detach "$v" -force >/dev/null 2>&1
done

RW="build/$NOMBRE-rw.dmg"
rm -f "$RW" "dist/$NOMBRE.dmg"
hdiutil create -volname "$NOMBRE" -srcfolder "$STAGE" -fs HFS+ -format UDRW -ov "$RW" >/dev/null 2>&1 \
  || { echo "No pude crear la imagen de disco."; pausa; exit 1; }

SALIDA=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" 2>/dev/null)
DEV=$(echo "$SALIDA" | grep -E '^/dev/' | head -1 | awk '{print $1}')
MNT=$(echo "$SALIDA" | grep -o '/Volumes/.*' | head -1)
DISCO=$(basename "$MNT")
sleep 2

# Ícono del disco (el punto papaya)
if [ -f "$NOMBRE.app/Contents/Resources/$NOMBRE.icns" ]; then
  cp "$NOMBRE.app/Contents/Resources/$NOMBRE.icns" "$MNT/.VolumeIcon.icns"
  # Marca la raíz del disco como "tiene ícono propio" (bandera kHasCustomIcon de FinderInfo)
  xattr -wx com.apple.FinderInfo "0000000000000000040000000000000000000000000000000000000000000000" "$MNT" 2>/dev/null \
    || echo "Aviso: no pude ponerle ícono al disco."
fi

echo "Acomodando la ventana del instalador (si macOS pregunta si Terminal puede controlar el Finder, acepta)..."
osascript <<APPLESCRIPT || echo "Aviso: no pude acomodar la ventana; el instalador funciona igual."
tell application "Finder"
  tell disk "$DISCO"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    try
      set pathbar visible of container window to false
    end try
    try
      set sidebar width of container window to 0
    end try
    set the bounds of container window to {200, 120, 860, 700}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 96
    set text size of opts to 13
    try
      set background picture of opts to file ".fondo:fondo.tiff"
    end try
    set position of item "$NOMBRE.app" of container window to {165, 150}
    set position of item "Aplicaciones" of container window to {495, 150}
    try
      set position of item "Instrucciones.pdf" of container window to {520, 360}
    end try
    -- Los archivos ocultos del instalador quedan fuera de la vista (por si alguien muestra los ocultos)
    repeat with oculto in {".fondo", ".fseventsd", ".VolumeIcon.icns", ".Trashes", ".DS_Store"}
      try
        set position of item oculto of container window to {900, 900}
      end try
    end repeat
    close
    open
    update without registering applications
    delay 2
    close
  end tell
end tell
APPLESCRIPT

chmod -Rf go-w "$MNT" 2>/dev/null
sync
hdiutil detach "$DEV" >/dev/null 2>&1 || { sleep 3; hdiutil detach "$DEV" -force >/dev/null; }

hdiutil convert "$RW" -format UDZO -imagekey zlib-level=9 -o "dist/$NOMBRE.dmg" >/dev/null 2>&1 \
  || { echo "No pude comprimir el instalador."; pausa; exit 1; }
rm -f "$RW"

echo ""
echo "Listo: dist/$NOMBRE.dmg ($(du -h "dist/$NOMBRE.dmg" | cut -f1))"
open -R "dist/$NOMBRE.dmg"
pausa
