# Limpiecito

**Limpiador gratuito para Mac**, hecho en Chile por [Punto Papaya](https://www.puntopapaya.com).

Limpiecito te muestra qué está ocupando espacio en tu Mac y te deja limpiarlo con un clic, revisando todo antes de borrar.

## Qué hace

- **Limpiar todo**: cachés, registros, cachés de edición y papelera, con un solo botón.
- **Cachés de edición**: Media Cache y Peak Files de Premiere, Disk Cache de After Effects y CacheClip de DaVinci Resolve (también en discos externos).
- **Duplicados**: encuentra archivos repetidos de más de 20 MB comparando su contenido y conserva el más antiguo.
- **Archivos grandes** (más de 500 MB) y **descargas antiguas** (más de 90 días), para que decidas tú.
- **Desinstalador**: borra apps junto con los restos que dejan en la Biblioteca.
- **Inicio de sesión**: muestra lo que se abre solo al prender el Mac.
- **Barra de menú**: espacio libre siempre a la vista y limpieza rápida.

Todo lo que borras pasa primero por la papelera. Solo vaciar la papelera es definitivo.

## Descargar

👉 **[Descargar Limpiecito.dmg](../../releases/latest/download/Limpiecito.dmg)**

Funciona en macOS 13 Ventura o posterior, en Mac con chip Apple y con Intel.

## Abrirla la primera vez

Limpiecito es gratis y no tiene la firma de pago de Apple, así que macOS la bloquea la primera vez. Hay que autorizarla una sola vez:

1. Arrastra Limpiecito a **Aplicaciones** y ábrela. En el aviso, aprieta **Listo**.
2. Ve a **Configuración del Sistema › Privacidad y seguridad**, baja hasta **Seguridad** y aprieta **Abrir igualmente**.
3. Vuelve a abrirla y confirma con **Abrir**.
4. Para que pueda revisar todo, actívala en **Privacidad y seguridad › Acceso total al disco**.

El instalador trae un PDF con estos pasos ilustrados.

## Colaborar

Limpiecito es gratis. Si te sirvió, puedes apoyar a Punto Papaya aquí:
**[link.mercadopago.cl/puntopapaya](https://link.mercadopago.cl/puntopapaya)**

## Construirla desde el código

Necesitas las Command Line Tools de Apple (`xcode-select --install`). No hace falta Xcode.

```bash
bash construir.command   # crea Limpiecito.app
bash crear_dmg.command   # crea dist/Limpiecito.dmg
```

El logotipo usa la fuente Spot Italic. El script la busca entre las fuentes instaladas o en `Fuente/fuentes/`, y la convierte en imagen: la fuente no se incluye en la app ni en este repositorio.

## Aviso

Limpiecito se entrega tal cual, sin garantías de ningún tipo. Revisa siempre lo que vas a borrar. Punto Papaya no se hace responsable por archivos eliminados.

---

Limpiecito by Punto Papaya
