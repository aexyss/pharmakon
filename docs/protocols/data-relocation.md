# PHARMAKON — Reubicación verificable de datos persistentes

- ID: `storage.data-relocation`
- Versión: 0.1
- Estado: flujo manual validado en casos de archivos personales y prefixes de compatibilidad; helper pendiente.
- Alcance: Linux, origen/destino locales con semántica POSIX, rsync y systemd cuando corresponda.
- Riesgo: medio; alto si se retira el original o se modifica fstab sin recuperación.

## 1. Objetivo

Reducir presión de almacenamiento moviendo datos a un volumen apropiado sin perder contenido, identidad de archivos ni rutas necesarias. Preferir configuraciones nativas; mantener compatibilidad mediante enlaces o montajes cuando esté justificado.

No es un backup. Dos ubicaciones en el mismo medio físico no constituyen protección independiente. No aplicarlo a bases de datos vivas, contenedores activos, raíz, archivos de arranque ni HOME completo sin un protocolo específico.

## 2. Puertas de seguridad

- Identificar origen y destino por montaje efectivo, filesystem e identidad persistente; comprobar capacidad e inodos.
- Elegir un destino exclusivo, vacío y no contenido dentro del origen; comprobar rutas canónicas y montajes anidados. Excluir alias del mismo árbol.
- Preservar respaldo independiente de datos irremplazables y definir recuperación.
- Cerrar aplicaciones y escritores; comprobar procesos, servicios, tareas y namespaces relevantes. No terminar procesos globalmente por coincidencia de nombre.
- Detectar enlaces externos, sockets, dispositivos, ACL, xattrs, propietarios numéricos y hardlinks que cruzan el límite del árbol. No asumir que todos los filesystems pueden preservarlos.
- Acordar estrategia y prueba funcional antes de copiar. Nunca aplicar chown/chmod recursivo indiscriminado.

## 3. Procedimiento manual

Los ejemplos usan Bash. SRC y DST son directorios absolutos seleccionados previamente; no tienen valores predeterminados. Verificar cada comando por separado.

### A. Inspección y copia

```bash
findmnt -T "${SRC:?falta el origen}"
findmnt -T "${DST:?falta el destino}"
df -hT "$SRC" "$DST"
du -xsh "$SRC"
stat -c '%u:%g %a %n' "$SRC" "$DST"
```

Comprobar que el destino pertenece al volumen esperado, no a la raíz por un montaje ausente. Elegir si se crea un subvolumen dedicado o un directorio normal; no habilitar cuotas o snapshots sin revisar sus efectos.

Con el origen quiescente y sin montajes anidados que deban excluirse:

```bash
rsync -aHAXS --numeric-ids --info=progress2 -- "${SRC:?}/" "${DST:?}/"
```

Ejecutar como el propietario o con privilegios justificados; los fallos de preservación de atributos impiden aprobar. `-a` preserva metadatos básicos y enlaces simbólicos; H/A/X preservan hardlinks, ACL y xattrs; S trata archivos dispersos. El slash final copia el contenido. Revisar los enlaces que apuntan fuera del árbol; no desreferenciarlos automáticamente.

### B. Comparación

```bash
rsync -aHAXScni --numeric-ids --delete --stats -- "$SRC/" "$DST/"
```

**Este comando incluye -n (simulación) obligatoriamente.** El --delete permite detectar extras del destino sin borrarlos; nunca quitar -n de este bloque. Registrar el código de salida inmediatamente. Exigir 0, ninguna diferencia y ausencia de errores; un exit 0 por sí solo no significa igualdad. Comparar propietarios, permisos y montajes.

### C. Redirección

Orden de preferencia:

1. Ruta nativa soportada por la aplicación.
2. Symlink de compatibilidad para rutas de usuario, sólo si aplicación y sandbox lo aceptan.
3. Bind mount cuando la aplicación necesita conservar una ruta o compartir datos entre bibliotecas; evaluar dependencias de systemd.

Para un symlink: con la aplicación cerrada, verificar que el nombre de respaldo no existe, renombrar el origen en el mismo filesystem y crear un enlace exacto al destino. No sustituir directorios existentes automáticamente.

```bash
(
  set -eu
  test -d "${SRC:?}" && test -d "${DST:?}" || exit 1
  test ! -e "$SRC.pre-migration" && test ! -L "$SRC.pre-migration" || exit 1
  mv -T -n -- "$SRC" "$SRC.pre-migration"
  test ! -e "$SRC" && test -d "$SRC.pre-migration" || exit 1
  ln -sT -- "$DST" "$SRC"
)
readlink -f -- "$SRC"
findmnt -T "$SRC/"
```

Verificar que el renombrado realmente ocurrió antes del ln (mv -n puede omitir una operación). Para bind mounts, preservar copia de fstab, modificar sólo las entradas aprobadas, identificar dependencia del montaje que contiene el origen y del montaje padre del destino. Revisar el diff, ejecutar `findmnt --verify --verbose`, interpretar advertencias y recargar systemd. Desmontar y montar sólo el bind relevante; abortar ante EBUSY. No usar mount -a como sustituto de la validación focalizada.

Ejemplo conceptual de fstab (las rutas son ilustrativas):

```fstab
/srv/storage/prefixes /srv/storage/library/compatdata none bind,x-systemd.requires-mounts-for=/srv/storage 0 0
```

Si hay varios consumidores de un origen común, inventariar y actualizar todos; un volumen no esencial con nofail puede dejar un directorio de destino accesible aunque el montaje falle. Considerar cómo impedir que la aplicación escriba en el filesystem equivocado.

### D. Verificación funcional

- Confirmar montaje/ruta efectiva y lectura-escritura con la identidad de la aplicación.
- Comprobar configuración, datos, operaciones nuevas y persistencia tras un reinicio o relanzamiento normal según el caso.
- Para entornos Wine/Proton, comprobar que el proceso usa el prefix migrado en vez de regenerarlo desde cero. Inspeccionar sólo las variables necesarias, no el entorno completo.
- Probar que la ruta anterior retirada no se recrea indebidamente.
- Verificar también jobs de backup: un enlace no garantiza que el contenido nuevo sea incluido.

### E. Retirada del original

Sólo cuando haya acuerdo explícito, respaldo o retención apropiados, ausencia de escritores, identidad del original y del destino confirmadas y prueba funcional satisfactoria. Revisar montajes anidados (incluidos bind mounts del mismo FS) con findmnt; no basta --one-file-system. El operador elimina exclusivamente la copia temporal identificada, no mediante un comodín. Registrar df antes y después.

## 4. Recuperación ante incidencias

Antes de retirar el original: cerrar la aplicación, revertir la configuración o fstab mediante el respaldo, desmontar únicamente los binds nuevos, retirar el enlace sólo si es realmente un symlink y restaurar el nombre original. Si hubo escrituras nuevas en destino, conservarlas y reconciliarlas antes de revertir. No sobrescribir a ciegas. Después de eliminar el original, la recuperación requiere una copia válida externa o el destino intacto.

## 5. Contrato del futuro helper

Propuesta:
- `pharmakon-storage relocate inspect`: rutas, espacio, enlaces, permisos, montajes y consumidores.
- `... plan`: estrategia, estimación, pruebas, rollback y comandos revisables.
- `... verify`: comparación de contenido/metadatos y montajes; genera evidencia.

Primera versión no hará copia, montaje, modificación de fstab ni eliminación por cuenta propia. Un modo de aplicación futura requerirá confirmación humana, bloqueo de concurrencia, revalidación de identidades y exclusión de eliminación automática del original.

Campos: operation_id, origin, destination, identities, byte_counts, metadata_requirements, redirection, consumers, copy_result, verification, functional_checks, rollback, disposition.

## 6. QA

Casos propuestos: destino ausente/lleno, rutas anidadas, archivos modificados durante copia, extras, error de rsync, hardlinks/ACL/xattrs, bind ocupado, fallo al arrancar, aplicación que rechaza symlinks, rollback con escrituras nuevas. Pruebas con directorios temporales e imágenes desechables.

Evidencia de referencia: copias reales verificadas por rsync, redirección mediante bind y symlink, persistencia de montajes y ejecución observada de una aplicación de compatibilidad. No implica validación universal; las aplicaciones no probadas y backups externos permanecen sujetos a comprobación.

Referencias:
- https://www.samba.org/ftp/rsync/rsync.1.html
- https://www.freedesktop.org/software/systemd/man/latest/systemd.mount.html
