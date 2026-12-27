# PHARMAKON — Control de cachés y almacenamiento temporal

- ID: `storage.cache-relocation`
- Versión: 0.1
- Estado: redirección manual y uso real observados; retención automatizada y límites duros pendientes.
- Alcance: Linux y aplicaciones nativas/Flatpak; caso de referencia con caché multimedia.
- Riesgo: medio, por cambios de configuración, sandbox y archivos en uso.

## 1. Objetivo

Controlar crecimiento variable sin alterar configuración, cuentas, proyectos ni estados persistentes. Distinguir caché de interfaz, caché de contenido y almacenamiento temporal del proceso.

Un subvolumen no impone una cuota por sí mismo. TMPDIR no es un límite de espacio ni una política de limpieza.

## 2. Inspección

Identificar instalación y versión, opciones nativas, permisos y ubicación efectiva. Medir en reposo, durante uso representativo y después de cerrar. Nunca asumir que una carpeta llamada cache contiene todos los datos temporales.

Ejemplos Bash: APP identifica una aplicación Flatpak y PID un proceso confirmado por el operador.

```bash
flatpak info --show-permissions "$APP"
flatpak override --user --show "$APP"
flatpak ps
sudo lsof -nP -p "$PID"
```

Mantener la salida privada y filtrar descriptores relevantes. Si un proceso escribe en /tmp dentro de un sandbox, comprobar el montaje que realmente ve mediante `df -hT /proc/$PID/root/<ruta>`. Comparar du normal con `du --apparent-size` para identificar archivos dispersos. No concluir que el tamaño lógico equivale a RAM ocupada.

## 3. Diseño y ejecución manual

- Separar datos regenerables de datos de usuario antes de migrar.
- Elegir un directorio exclusivo por aplicación sobre un montaje validado, fuera de backups ordinarios de datos persistentes; conservar la configuración original.
- Cerrar la aplicación y sus procesos secundarios; aplicar el protocolo data-relocation si se conserva el contenido.
- Preferir la ruta nativa del servidor o aplicación. En entornos Flatpak, conceder sólo la ruta necesaria, no acceso general al host.
- Si el cambio afecta al directorio temporal del proceso, probar primero un lanzamiento puntual con TMPDIR. No alterar /tmp del sistema ni TMPDIR global.
- Comprobar desde dentro del sandbox la ruta efectiva y acceso de escritura. Una prueba de permisos no demuestra que la aplicación acepte dicha ruta.

Ejemplo Flatpak (TARGET es una ruta absoluta dedicada ya creada; APP es el ID confirmado). Registrar el override previo de usuario antes de modificarlo:

```bash
flatpak override --user --show "$APP"
flatpak run --filesystem="$TARGET:rw" --env=TMPDIR="$TARGET/tmp" "$APP"
```

Para la prueba, crear la subcarpeta tmp con permisos apropiados previamente. Tras validar, el operador puede registrar un override persistente con la misma ruta y variable. Si ya existían overrides, conservarlos y restaurar sólo los ajustes modificados; no usar reset global indiscriminadamente.

## 4. Validación experimental

Mantener el contenido de prueba y versión constantes cuando sea posible; cambiar una variable cada vez. Registrar:

| Control | Evidencia |
|---|---|
| Acceso | Ruta canónica y escritura posible desde el sandbox |
| Uso efectivo | Archivos abiertos o crecimiento observable en el destino |
| Funcionalidad | Reproducción u operación representativa sin regresión |
| Persistencia | Relanzamiento normal sin flags manuales |
| Origen | Sin crecimiento anómalo de los directorios previstos |
| Retención | Medición después del cierre, residuos identificados |

Caso relevante: una aplicación aceptó el symlink a nivel de sandbox pero lo rechazó por lógica interna y recurrió a un directorio temporal. El uso nativo de su parámetro de ruta y un TMPDIR específico permitieron observar crecimiento en el almacenamiento dedicado. No generalizar nombres de ajustes entre aplicaciones; el helper debe requerir un adaptador explícito o inspección humana.

## 5. Política de retención (diseño, no implementada)

Cada aplicación tendrá una regla explícita: ruta exacta, tipo de datos, propietario, regenerabilidad verificada, retención, límite blando, límite crítico, método de detección de uso y aprobación humana. Valores de tiempo y capacidad configurables; no imponer valores universales.

- Preferir la limpieza nativa de la aplicación.
- Nunca recorrer todo HOME para eliminar archivos por antigüedad.
- No eliminar configuración, descargas intencionales, prefixes ni bases de datos.
- Si el proceso está en uso, no se puede determinar su estado o el montaje no coincide, bloquear.
- Una prueba de proceso ausente no evita por sí sola una carrera con un nuevo lanzamiento; una automatización de limpieza requerirá coordinación/lock con el ciclo de vida de la aplicación o limpieza administrativa manual.
- Antes de cualquier eliminación futura: plan de candidatos, tamaño, identidades, comprobación de enlaces y montajes, y confirmación explícita. No seguir symlinks.
- Si se plantean cuotas Btrfs, evaluar soporte, rendimiento, snapshots y alcance por volumen antes de habilitarlas. Alertas no equivalen a cuotas.

## 6. Helper y QA

Propuesta: `pharmakon-storage cache inspect`, `cache plan`, `cache verify`. La primera versión solo diagnostica y emite planes. No manipula configuración, overrides, montajes ni archivos automáticamente.

Contrato: app_id, app_version, installation_type, cache_class, host_path, sandbox_path, effective_mount, logical_bytes, allocated_bytes, activity_state, policy, checks, rollback.

Pruebas propuestas: symlink rechazado, sandbox deniega destino, fallback a tmpfs, archivo disperso, cacheRoot que la app sobrescribe, TMPDIR ignorado, destino desmontado, proceso activo, residuos tras cierre, configuración preexistente y actualización de aplicación.

Referencia: https://docs.flatpak.org/en/latest/sandbox-permissions.html

## Caso anonimizado de Stremio en Flatpak

En esta instalación, el servidor rechazó un enlace simbólico en `stremio-cache` pese a poder escribir en el destino. El proceso abrió archivos bajo su propio `/tmp`. Para distinguir espacio asignado de tamaño aparente se compararon `du -sh` y `du -sh --apparent-size` desde la vista del proceso.

1. Cerrar la aplicación, conservar los overrides existentes y respaldar `server-settings.json` dentro de `.stremio-server` en los datos privados de la aplicación.
2. Restaurar el directorio real anterior. Comprobar que el enlace apunta al destino esperado antes de desvincularlo. Conservar la caché de interfaz por separado.
3. Preparar dos directorios reales, por ejemplo `/srv/cache/player/streaming` y `/srv/cache/player/tmp`. Autorizar únicamente el árbol dedicado mediante `flatpak override --user --filesystem=/srv/cache/player:rw com.stremio.Stremio`.
4. Si la instalación expone `cacheRoot`, cambiar sólo ese campo a la ruta absoluta de streaming. Validar el JSON. Ensayar TMPDIR únicamente para esta aplicación. Si hace falta conservarlo, usar `flatpak override --user --env=TMPDIR=/srv/cache/player/tmp com.stremio.Stremio`.
5. Reproducir una muestra y comprobar qué directorio crece. En la prueba creció el de streaming y el temporal quedó vacío. El límite configurado y la limpieza posterior requieren pruebas aparte.

Para revertir, cerrar la aplicación, restaurar el JSON, el directorio anterior y los permisos y variables previos. Preservar los overrides ajenos a la prueba.
