#!/bin/bash
# Construye Limpiecito.app (universal: chip Apple + Intel) con las Command Line Tools de Apple.
# Uso: bash construir.command            (abre el Finder al terminar)
#      bash construir.command --sin-abrir (lo usa el actualizador y crear_dmg.command)
cd "$(dirname "$0")" || exit 1
SIN_ABRIR=0
[ "$1" = "--sin-abrir" ] && SIN_ABRIR=1
pausa() { [ $SIN_ABRIR = 0 ] && read -n 1 -s -r -p "Presiona una tecla para cerrar..." && echo; }

VERSION="2.0"
BUILD="6"
# Repositorio de GitHub donde publicas los Releases (usuario/repositorio).
# La app revisa ahí si hay versiones nuevas. Cámbialo si tu usuario es otro.
REPO="puntopapaya/limpiecito"
APP="Limpiecito.app"

echo "== Limpiecito $VERSION: construyendo la app =="

if ! xcode-select -p >/dev/null 2>&1; then
  echo "No encontré las Command Line Tools. Se abrirá el instalador de Apple."
  echo "Cuando termine, vuelve a correr este archivo."
  xcode-select --install
  pausa
  exit 1
fi

rm -rf "$APP" build/bin
mkdir -p build/bin "$APP/Contents/MacOS" "$APP/Contents/Resources"

compilar() {
  xcrun swiftc -O -parse-as-library -target "$1-apple-macos13.0" \
    Fuente/Limpiecito.swift -o "build/bin/Limpiecito-$1" 2> "build/bin/registro-$1.txt"
}

echo "Compilando para Mac con chip Apple..."
if ! compilar arm64; then
  grep -E "error" -A3 build/bin/registro-arm64.txt | head -60
  echo ""
  echo "La compilación falló. Copia el error de arriba y mándamelo."
  pausa
  exit 1
fi

echo "Compilando para Mac con Intel..."
if compilar x86_64; then
  lipo -create build/bin/Limpiecito-arm64 build/bin/Limpiecito-x86_64 -output "$APP/Contents/MacOS/Limpiecito"
else
  echo "Aviso: no pude compilar para Intel; esta versión solo funcionará en Mac con chip Apple."
  cp build/bin/Limpiecito-arm64 "$APP/Contents/MacOS/Limpiecito"
fi

# Ícono (el punto papaya)
if [ -f Fuente/icono.png ]; then
  ICONSET="$(mktemp -d)/Limpiecito.iconset"
  mkdir -p "$ICONSET"
  for s in 16 32 128 256 512; do
    sips -z $s $s Fuente/icono.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    d=$((s*2))
    sips -z $d $d Fuente/icono.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Limpiecito.icns"
fi

# Logotipo en Spot Italic: se dibuja como imagen, así la fuente no viaja dentro de la app.
# Busca primero en Fuente/fuentes/ y después entre las fuentes instaladas en este Mac.
FUENTE_LOGO=""
for f in Fuente/fuentes/*.otf Fuente/fuentes/*.ttf Fuente/fuentes/*.OTF Fuente/fuentes/*.TTF; do
  [ -f "$f" ] && FUENTE_LOGO="$f" && break
done
if [ -z "$FUENTE_LOGO" ]; then
  if [ -f build/fuente-logo.txt ] && [ -f "$(cat build/fuente-logo.txt)" ]; then
    FUENTE_LOGO="$(cat build/fuente-logo.txt)"
  else
    echo "Buscando la fuente Spot Italic en este Mac (puede tardar un poco)..."
    # 1) archivos con "spot" en el nombre en las carpetas de fuentes
    FUENTE_LOGO=$(find "$HOME/Library/Fonts" /Library/Fonts -maxdepth 2 -type f -iname '*spot*' \
      \( -iname '*.otf' -o -iname '*.ttf' \) 2>/dev/null | grep -i 'ital' | head -1)
    # 2) lo que macOS tiene registrado (incluye fuentes activadas por apps)
    if [ -z "$FUENTE_LOGO" ]; then
      FUENTE_LOGO=$(system_profiler SPFontsDataType 2>/dev/null | awk '
        /^ *Location:/ { sub(/^ *Location: /, ""); loc = $0 }
        /(Full Name|Family): .*[Ss][Pp][Oo][Tt]/ && /[Ii]talic|[Oo]blique/ { print loc; exit }')
    fi
  fi
fi

if [ -n "$FUENTE_LOGO" ] && [ -f "$FUENTE_LOGO" ]; then
  echo "$FUENTE_LOGO" > build/fuente-logo.txt
  echo "Fuente del logotipo: $FUENTE_LOGO"
  if xcrun swift Fuente/herramientas/logotipo.swift "$FUENTE_LOGO" "$APP/Contents/Resources/logotipo.png" >/dev/null 2>build/bin/registro-logo.txt; then
    cp "$APP/Contents/Resources/logotipo.png" build/logotipo.png
    echo "Logotipo con Spot Italic listo."
  else
    echo "Aviso: no pude dibujar el logotipo; la app usará una itálica del sistema."
  fi
elif [ -f build/logotipo.png ]; then
  cp build/logotipo.png "$APP/Contents/Resources/logotipo.png"
else
  echo ""
  echo "*** Aviso: no encontré la fuente Spot Italic, así que el nombre sale con una itálica del sistema."
  echo "*** Copia el archivo de la fuente (.otf o .ttf) en Fuente/fuentes/ y vuelve a construir."
  echo ""
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Limpiecito</string>
  <key>CFBundleDisplayName</key><string>Limpiecito</string>
  <key>CFBundleIdentifier</key><string>com.puntopapaya.limpiecito</string>
  <key>CFBundleExecutable</key><string>Limpiecito</string>
  <key>CFBundleIconFile</key><string>Limpiecito</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>CFBundleDevelopmentRegion</key><string>es</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHumanReadableCopyright</key><string>Limpiecito by Punto Papaya. Gratis, sin garantías.</string>
  <key>LimpiecitoRepo</key><string>$REPO</string>
  <key>NSAppleEventsUsageDescription</key><string>Limpiecito usa el Finder para vaciar la papelera.</string>
</dict>
</plist>
PLIST

codesign --force --deep -s - "$APP" >/dev/null 2>&1

echo ""
echo "Listo: $APP ($(lipo -archs "$APP/Contents/MacOS/Limpiecito" 2>/dev/null))"
if [ $SIN_ABRIR = 0 ]; then
  open -R "$APP"
  pausa
fi
exit 0
