# Cómo publicar Limpiecito en GitHub

Todo se hace desde el navegador. No necesitas instalar git.

## 1. Crea la cuenta

1. Entra a [github.com/signup](https://github.com/signup) y crea una cuenta. Te sugiero usar el nombre de la productora, por ejemplo **puntopapaya**.
2. Confirma el correo que te llega.

## 1.5. Avísale a la app dónde buscar actualizaciones

Limpiecito revisa en tus Releases de GitHub si hay una versión nueva y se actualiza sola. Para eso tiene que saber tu usuario.

1. Abre `construir.command` con TextEdit.
2. Busca la línea `REPO="puntopapaya/limpiecito"`.
3. Si tu usuario de GitHub no es `puntopapaya`, cámbialo. Por ejemplo, si quedó `edosegura`, la línea queda `REPO="edosegura/limpiecito"`.
4. Guarda y vuelve a correr `bash crear_dmg.command` para que el .dmg salga con el dato correcto.

Hazlo **antes** de publicar la primera versión: quien descargue una versión sin este dato no va a recibir los avisos.

## 2. Crea el repositorio

1. Arriba a la derecha aprieta **+ › New repository**.
2. Completa:
   - **Repository name:** `limpiecito`
   - **Description:** `Limpiador gratuito para Mac, por Punto Papaya`
   - Marca **Public**.
   - No marques "Add a README" (ya viene uno en la carpeta).
3. Aprieta **Create repository**.

## 3. Sube el código

1. En la página del repositorio, aprieta el enlace **uploading an existing file**.
2. Desde la carpeta Limpiecito del Escritorio, arrastra **solo estos archivos y carpetas**:
   - `Fuente` (la carpeta completa, **pero borra antes** cualquier archivo de fuente `.otf` o `.ttf` que hayas puesto en `Fuente/fuentes/`)
   - `construir.command`
   - `crear_dmg.command`
   - `README.md`
   - `PUBLICAR_EN_GITHUB.md`
   - `.gitignore` (si no lo ves, en el Finder aprieta Cmd + Mayús + . para mostrar los archivos ocultos)
3. **No subas** `Limpiecito.app`, la carpeta `build` ni la carpeta `dist`. El .dmg se sube aparte, en el paso 4.
4. Abajo, en "Commit changes", escribe `Limpiecito 2.0` y aprieta **Commit changes**.

> La fuente Spot Italic no se sube nunca: tiene licencia propia. El script la usa solo para dibujar el logotipo como imagen.

## 4. Publica el instalador (Release)

1. En la columna derecha del repositorio, aprieta **Releases › Create a new release**.
2. En **Choose a tag**, escribe `v2.0` y aprieta **Create new tag: v2.0**. El número del tag tiene que ser el mismo de `VERSION` en `construir.command`: la app compara esos números para saber si hay una versión nueva.
3. **Release title:** `Limpiecito 2.0`
4. En la descripción puedes pegar esto:

   ```
   Primera versión pública de Limpiecito, el limpiador gratuito para Mac de Punto Papaya.

   Descarga Limpiecito.dmg, abre el instalador y arrastra la app a Aplicaciones.
   La primera vez macOS te pedirá autorizarla: el instalador trae un PDF con los pasos.

   ¿Te sirvió? Colabora en https://link.mercadopago.cl/puntopapaya
   ```

5. En el recuadro **Attach binaries**, arrastra `dist/Limpiecito.dmg`. El archivo tiene que llamarse exactamente `Limpiecito.dmg`, así el enlace de descarga del README siempre apunta a la última versión.
6. Aprieta **Publish release**.

## 5. Comparte el enlace

- Página del proyecto: `https://github.com/TU-USUARIO/limpiecito`
- Descarga directa de la última versión: `https://github.com/TU-USUARIO/limpiecito/releases/latest/download/Limpiecito.dmg`

Cambia `TU-USUARIO` por tu nombre de usuario de GitHub.

## Cuando saques una versión nueva

1. Abre `construir.command` con un editor de texto y cambia la línea `VERSION="2.0"` (por ejemplo a `"2.1"`). Sube también en uno el número de `BUILD`.
2. Corre `bash crear_dmg.command` en la Terminal.
3. En GitHub, sube los archivos que cambiaron (en la página del repositorio, **Add file › Upload files**).
4. Crea un Release nuevo (`v2.1`) y adjunta el `dist/Limpiecito.dmg` nuevo.

Apenas publiques el Release, todos los que tengan Limpiecito van a ver arriba el aviso **"Hay una versión nueva"** la próxima vez que la abran. Con **Actualizar ahora** se descarga, se instala y se vuelve a abrir sola.

Revisa siempre dos cosas, o el aviso no aparece:
- El tag es mayor que la versión anterior (`v2.1` después de `v2.0`).
- El archivo adjunto se llama exactamente `Limpiecito.dmg`.

## Opcional: licencia

Si quieres que otros puedan reutilizar el código, en el repositorio aprieta **Add file › Create new file**, ponle de nombre `LICENSE` y GitHub te ofrece plantillas (la más común es MIT). Si no agregas licencia, el código queda visible pero todos los derechos siguen siendo tuyos.
