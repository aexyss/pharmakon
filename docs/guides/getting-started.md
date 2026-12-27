# Cómo usar PHARMAKON en Linux

[Inicio](../../README.md) · [Catálogo](../protocols/protocol-index.md) · [Seguridad](../design/safety-model.md)

Puedes empezar con una inspección local sin USB. Si ya tienes Ventoy, salta del paso 2 al 4. Para preparar una memoria vacía, sigue todos los pasos. Los bloques usan Bash y comparten variables. Si usas Fish, abre `bash` primero. Ejecuta cada bloque por separado y detente ante un error.

## 1. Obtener el proyecto y hacer una primera inspección

En GitHub, selecciona la rama que contiene esta guía. Para clonar, sustituye el texto entre comillas por el nombre de esa rama. Si ya tienes el repositorio, abre su raíz y comprueba la revisión con `git status -sb`.

```bash
RAMA='docs/storage-protocols'
git clone --branch "$RAMA" https://github.com/aexyss/pharmakon.git
cd pharmakon
git log -1 --oneline
ls scripts/linux docs/protocols
```

Una vez integrada la guía en `main`, puedes usar `RAMA=main`. Comprueba que aparecen ambos scripts y `protocol-index.md`.

```bash
findmnt -T "$HOME" -o TARGET,SOURCE,FSTYPE
df -hT "$HOME"
df -i "$HOME"
du -xhd1 "$HOME" | sort -hr | head -n 12
```

`findmnt` identifica el montaje efectivo. Si devuelve `/`, HOME comparte ese montaje. `df` mide el sistema de archivos completo y `du` recorre tu árbol sin cruzar a otros dispositivos. La fila del propio HOME ya incluye sus subdirectorios. Los errores de acceso dejan la medición incompleta.

**Primer resultado útil.** Si el directorio más grande es una caché, sigue [control de cachés](../protocols/cache-relocation.md). Si son proyectos, sigue [reubicación verificable](../protocols/data-relocation.md). Si no cuadra el espacio, continúa con la [auditoría](../protocols/storage-audit.md). Aquí termina la práctica sin USB.

## 2. Distinguir disco, partición y punto de montaje

Para el recorrido completo necesitas Git, Bash, GNU coreutils, util-linux, grep y soporte exFAT. La instalación nueva también requiere sudo y Ventoy disponible localmente. La lectura de los protocolos funciona aunque el sistema de rescate carezca de estas herramientas.

```bash
lsblk -o NAME,PATH,TYPE,TRAN,SIZE,MODEL,FSTYPE,LABEL,MOUNTPOINTS
```

Compara el inventario antes y después de conectar la memoria. Identifica el disco completo por transporte USB, modelo y capacidad. Verifica en privado el número de serie si hay varios candidatos. El instalador imprime ese dato. Evita publicar su salida.

| Entrada | Ejemplo ficticio | Uso |
|---|---|---|
| Disco completo | `/dev/sdX` | Vista previa o instalación de Ventoy |
| Partición de datos | `/dev/sdX1` | Montar desde el gestor de archivos |
| Directorio montado | `/mnt/kit` | Crear carpetas y copiar contenido |

Las rutas de ejemplo no identifican tu dispositivo. Si aparece una partición `VTOYEFI` y la partición de datos ya está preparada, ve al paso 4. Deja intacta la partición EFI.

## 3. Instalar Ventoy sólo en una memoria que puedas borrar

Obtén Ventoy siguiendo las [instrucciones del proyecto](https://www.ventoy.net/en/doc_start.html). Revisa qué ejecutable encuentra el script y confirma que es el instalador de confianza. Ejecuta primero la vista previa.

```bash
command -v ventoy || command -v Ventoy2Disk.sh
read -r -p 'Disco USB completo: ' DISK
bash scripts/linux/install-ventoy.sh "${DISK:?falta el disco}"
```

Espera `Preview mode. No changes were made.` Si falla la identificación, detente. La vista previa comprueba el tipo de dispositivo, pero no garantiza que sea seguro borrarlo.

> **Pérdida de datos.** El siguiente bloque solicita una instalación nueva. Conserva una copia verificada de lo que necesites. Desmonta únicamente las particiones de esa memoria, sin expulsar el disco. Comprueba de nuevo su identidad y que no haya montajes, swap ni otros consumidores activos. Si has reconectado la memoria, repite la identificación.

```bash
bash scripts/linux/install-ventoy.sh "${DISK:?falta el disco}" --apply
```

El script solicita `INSTALL` seguido de la ruta real del disco. Cancela si algo no coincide. El instalador puede pedir más confirmaciones. Al terminar, vuelve a consultar `lsblk` y monta la partición de datos exFAT desde el gestor de archivos.

## 4. Crear las carpetas

Introduce el directorio donde está montada la partición de datos. Comprueba que `SOURCE` corresponde a la memoria identificada y que aparece `exfat` con escritura habilitada.

```bash
read -r -p 'Punto de montaje de datos: ' USB
findmnt --mountpoint "${USB:?falta el montaje}" -o TARGET,SOURCE,FSTYPE,OPTIONS
df -hT "$USB"
```

```bash
bash scripts/linux/bootstrap.sh "${USB:?falta el montaje}"
ls -ld "$USB"/{boot,documentation,drivers,logs,scripts,toolkit,transfer,ventoy}
```

Espera `PHARMAKON initialized successfully.` El script crea directorios con `mkdir -p`. Si rechaza el formato o falta `VTOYEFI`, revisa el dispositivo elegido. Evita reformatear una memoria para resolver un error de identificación.

## 5. Llevar los protocolos sin conexión

Desde la raíz del clon, confirma otra vez el montaje. Copia los Markdown públicos y el manifiesto. El ejemplo conserva la estructura relativa entre protocolos y diseño. Si ya hay archivos del mismo nombre, revisa cada pregunta de sobrescritura. Conserva las notas privadas fuera de estos directorios.

```bash
(
  set -eu
  mountpoint -q -- "${USB:?}"
  for area in protocols design; do
    mkdir -p -- "$USB/documentation/$area"
    for file in docs/"$area"/*.md; do
      dest="$USB/documentation/$area/$(basename "$file")"
      cmp -s -- "$file" "$dest" || cp -i -- "$file" "$dest"
      cmp -- "$file" "$dest"
    done
  done
  cmp -s -- manifests/tools.json "$USB/documentation/tools.json" || cp -i -- manifests/tools.json "$USB/documentation/tools.json"
  cmp -- manifests/tools.json "$USB/documentation/tools.json"
  sync
  echo 'Copia de documentación verificada'
)
```

Abre `documentation/protocols/protocol-index.md` en la memoria con un lector Markdown o un editor de texto. Comprueba que puedes consultar el procedimiento elegido sin red. Los scripts y esta guía permanecen en el clon.

## 6. Añadir y comprobar una imagen

Consulta [tools.json](../../manifests/tools.json) para elegir la categoría. Descarga la ISO desde el proyecto original y valida su procedencia mediante la firma o el mecanismo de verificación publicado para esa versión. Los hashes locales del manifiesto sirven para comparar copias. Si no puedes establecer la autenticidad, deja la imagen pendiente y evita arrancarla.

El ejemplo copia una ISO de rescate. Para una distribución Linux cambia `boot/rescue` por `boot/linux`. Revisa el espacio libre y deja margen. El bloque se detiene si ya existe el nombre de destino.

```bash
read -r -p 'Ruta absoluta de la ISO verificada: ' ISO
(
  set -eu
  mountpoint -q -- "${USB:?}"
  test -f "${ISO:?}"
  dest="$USB/boot/rescue/$(basename "$ISO")"
  if test -e "$dest"; then echo 'El destino ya existe'; exit 1; fi
  cp -n -- "$ISO" "$dest"
  sync
  cmp -- "$ISO" "$dest"
  echo 'ISO y copia coinciden'
)
```

Ante un error, no arranques esa copia. Revisa espacio, permisos y conexión. Para comprobar la lectura posterior, expulsa correctamente, reconecta, vuelve a identificar el montaje y repite la comparación con el archivo original.

## 7. Probar el arranque sin intervenir los discos

1. Expulsa la memoria de forma segura. En el equipo autorizado, usa el menú de arranque de una sola vez y selecciona la entrada UEFI del USB.
2. Elige la ISO en Ventoy. Si Secure Boot bloquea el inicio, registra el resultado y vuelve al sistema instalado. La práctica inicial no requiere cambiar claves ni desactivar protecciones.
3. En la sesión live, abre una terminal. Comprueba qué discos se detectan y si existen las herramientas del protocolo elegido.

```bash
lsblk -f
for tool in btrfs rsync smartctl; do
  command -v "$tool" || printf 'Falta %s\n' "$tool"
done
```

4. Si la partición de datos no aparece montada, identifícala antes de acceder a la documentación. No des por válidas las rutas ni los nombres de dispositivo del sistema anterior.
5. Apaga la sesión live, retira el USB y comprueba que el sistema instalado vuelve a arrancar.

Registra por separado la versión de la ISO, verificación de origen, copia, arranque, detección de discos, herramientas ausentes y retorno al sistema. Una prueba de arranque no demuestra que se haya restaurado un respaldo. Antes de cualquier escritura, lee el protocolo completo y define cómo recuperar los datos.
