# PHARMAKON — Auditoría de ocupación y crecimiento de almacenamiento

- ID: `storage.home.audit`
- Versión: 0.1
- Estado: procedimiento manual observado en Linux; helper pendiente.
- Alcance: GNU/Linux, almacenamiento local, ext4/Btrfs y montajes explícitos.
- Riesgo: bajo en modo inspección; los informes pueden contener información privada.

## 1. Objetivo

Explicar por qué un filesystem se aproxima a su límite, identificar consumidores y elaborar un plan de mantenimiento sin eliminar datos ni alterar aplicaciones. Aunque HOME es el caso de referencia, el protocolo también aplica a volúmenes de servicios y datos.

No confundir liberar espacio con mejorar la arquitectura. Un traslado puede resolver la presión del origen pero trasladar el riesgo al destino.

## 2. Precondiciones

- Seleccionar los puntos de montaje explícitamente y comprobar que realmente están montados.
- Identificar filesystems, subvolúmenes, bind mounts, enlaces y dispositivos físicos.
- Obtener autorización para leer directorios privados y usar root sólo donde sea imprescindible.
- Mantener los informes locales; redactar nombres, rutas, UUID, seriales y cualquier secreto antes de publicar.
- No ejecutar limpieza, cambios de permisos, balance, scrub o traslado automáticamente.

## 3. Procedimiento manual

Los bloques son ejemplos GNU/Linux para Bash. Adaptar las rutas a la máquina; no ejecutarlos en bloque sin revisar.

### A. Línea base

```bash
findmnt -T /
findmnt -T /home
findmnt -R /home
df -hT / /home
df -i / /home
lsblk -o NAME,PATH,SIZE,FSTYPE,LABEL,MOUNTPOINTS
```

Registrar tamaño, uso, disponibilidad, inodos y hora. En Btrfs, consultar también `btrfs filesystem usage <montaje>` cuando corresponda. Usar el porcentaje reportado por df; en ext4 los bloques reservados hacen que capacidad, uso y disponibilidad no sean una suma simple.

### B. Distribución y candidatos

```bash
sudo du -xhd1 /home | sort -h
sudo du -xhd2 "$HOME/.local" "$HOME/.cache" "$HOME/.config" | sort -hr | head -n 40
find "$HOME" -xdev -type f -size +1G -printf '%s\t%p\n'
find "$HOME" -maxdepth 2 -type l -printf '%p -> %l\n'
```

`-x` evita cruzar filesystems distintos, pero no garantiza excluir bind mounts del mismo filesystem. Contrastar con findmnt; no sumar padres con hijos ni rutas que representan los mismos datos. Hardlinks, reflinks, snapshots, compresión y archivos dispersos complican la comparación. Un error de permisos es evidencia incompleta, no cero bytes.

### C. Discrepancia entre df y du

```bash
sudo lsof +L1
```

Buscar archivos borrados todavía abiertos en el filesystem objetivo; registrar PID, tamaño lógico y aplicación responsable sin volcar argumentos ni variables de entorno. El espacio reclamable depende de los bloques asignados, no sólo del tamaño lógico. Verificar también reservas, metadatos, archivos ocultos bajo montajes y snapshots cuando apliquen.

No matar procesos automáticamente; confirmar que el servicio puede cerrar sin pérdida de trabajo. Medir de nuevo tras cierre normal o reinicio planificado.

### D. Clasificación

| Clase | Acción inicial |
|---|---|
| Configuración, credenciales, bases de datos, estados de servicios | Preservar y respaldar |
| Datos personales y proyectos | Conservar; valorar traslado |
| Prefixes Wine/Proton | Tratar como estado persistente, no caché |
| Instaladores, paquetes, runtimes | Evaluar necesidad y ruta soportada |
| Cachés y temporales | Confirmar que son regenerables; medir crecimiento |
| Identidad retirada o datos sin propietario reconocido | Investigar UID/GID, ACL y contexto de contenedor |
| Desconocida | No modificar |

Comparar espacio de origen y destino, impacto en backups, montajes, permisos y comportamiento si el destino no está disponible.

## 4. Criterios de aceptación

- Inventario fechado, sin dobles conteos conocidos y con límites de medición explícitos.
- Consumidores clasificados y priorizados por tamaño, crecimiento, importancia y riesgo.
- Diferencias de df/du explicadas o marcadas UNKNOWN.
- Plan independiente para cada intervención; ninguna modificación en el modo de auditoría.
- Mediciones antes y después utilizando las mismas rutas y método.

## 5. Contrato del futuro helper

Propuesta: `pharmakon-storage audit --mount <ruta> --depth <n> --output <ruta>`.

Entradas: montajes autorizados, profundidad y permisos de lectura. Salida: identidad del filesystem, capacidad en bytes, inodos, árbol resumido, errores de lectura, montajes anidados, candidatos, clasificación humana y estado PASS/FAIL/UNKNOWN. No ejecutar comandos a partir de texto generado por aplicaciones. Evitar escaneos costosos periódicos; acotar tiempo y profundidad.

Pruebas: mount ausente, disco lleno, archivo borrado abierto, bind mount, permisos insuficientes, nombres con espacios y Unicode, enlaces rotos, sparse/hardlinks, Btrfs comprimido, salida incompleta.

## 6. Evidencia y límites

Se observó en un sistema real una discrepancia entre el espacio reportado y los archivos visibles, asociada a un archivo eliminado que seguía abierto. También se identificaron datos pesados legítimos y se priorizaron traslados selectivos. Esto no valida el futuro helper ni todos los tipos de filesystem.

Referencias: manuales locales `df(1)`, `du(1)`, `findmnt(8)`, `lsof(8)`, `btrfs-filesystem(8)`.
