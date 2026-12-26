# PHARMAKON — Retirada de una raíz obsoleta y ampliación de Btrfs

- ID: `storage.btrfs.reclaim`
- Versión del protocolo: 0.2
- Estado: procedimiento manual validado en una intervención real; helper pendiente de implementación.
- Alcance de referencia: Linux x86-64, UEFI, entorno live de rescate, raíz obsoleta ext4 y destino Btrfs independiente con perfiles Data,single / Metadata,DUP / System,DUP.
- Riesgo: alto. Contiene una operación irreversible sobre la partición candidata.

## 1. Objetivo

Recuperar una partición que contiene una instalación Linux retirada e incorporarla como miembro de un filesystem Btrfs existente, incluso si la partición no es contigua a sus miembros actuales. Evitar desplazar límites de particiones, recrear el destino o reinstalar el sistema activo.

No es una conversión ext4→Btrfs que conserve los datos de origen. Tampoco es un procedimiento de recuperación de datos, RAID, reparación de corrupción ni migración de la raíz activa. La antigua instalación se sacrifica de forma deliberada.

El operador ejecuta las acciones de escritura. La primera versión del helper solamente inspeccionará, planificará y verificará.

## 2. Precondiciones y puertas de seguridad

- Tener un medio de rescate probado y capacidad de arrancar la instalación activa.
- Disponer de respaldo verificable del destino y de cualquier contenido que deba sobrevivir, preferiblemente en otro dispositivo físico. Registrar el descarte deliberado de datos exclusivos de la candidata.
- Identificar inequívocamente la raíz activa, ESP, candidatos, swap, destino y sus miembros. Los nombres de dispositivo pueden cambiar entre arranques.
- Verificar identidad mediante PARTUUID, UUID, tamaño, modelo e identificadores persistentes; comprobar también dependencias mediante LVM, dm-crypt, RAID, mounts, swap y holders.
- Revisar la salud física de los dispositivos y los errores de Btrfs. No reiniciar contadores para aprobar un control.
- Excluir topologías ambiguas, perfiles distintos del alcance de referencia, miembros ausentes, operaciones concurrentes conflictivas y dependencias de arranque sin resolver.
- Un control crítico FAIL o UNKNOWN impide continuar.
- No confundir varios miembros situados sobre un mismo disco físico con redundancia frente a fallo del disco. Data,single no duplica datos.
- No ejecutar mkfs, wipefs, btrfs check --repair, modificaciones de GPT, conversiones de perfiles ni balances completos como parte de este runbook.

## 3. Procedimiento manual

Los ejemplos presuponen una shell POSIX/Bash en el entorno de rescate. Las variables OLD_EXT4, ACTIVE_MEMBER, DEST_MEMBER y ESP_DEVICE representan rutas elegidas por el operador tras verificar sus identidades. No tienen valores predeterminados. No copiar bloques como un script automatizado; comprobar cada resultado.

### A. Inventario desde el sistema activo

Registrar qué raíz se encuentra realmente montada, sus dependencias y configuraciones de arranque, antes de iniciar el entorno live:

```bash
findmnt -T /
findmnt -T /home
findmnt
lsblk -o NAME,PATH,SIZE,MODEL,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINTS
swapon --show
efibootmgr -v
```

Inspeccionar fstab, configuración de GRUB o systemd-boot según corresponda, entradas de firmware, parámetros de raíz, subvolumen activo y dependencias de servicios. Una entrada de recuperación que referencia la raíz retirada quedará obsoleta y debe quedar fuera del arranque principal. Registrar la evidencia privadamente.

### B. Inspección en el entorno de rescate

Arrancar el medio live (por ejemplo, SystemRescue); no seleccionar la entrada que se pretende retirar.

```bash
uname -r
btrfs --version
lsblk -o NAME,PATH,SIZE,MODEL,SERIAL,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINTS
findmnt
swapon --show
btrfs filesystem show
efibootmgr -v
```

Comparar con el inventario activo. Inspeccionar tablas de particiones con parted usando únicamente print free y salud física con smartctl -a cuando proceda. Verificar también consumidores y holders. No seleccionar el medio live ni un miembro actual del destino.

Crear puntos de montaje separados tras comprobar que no están ocupados:

```bash
mkdir -p /mnt/oldroot /mnt/active /mnt/destination /mnt/efi
```

Para la topología descrita, montar únicamente tras identificar los sistemas de archivos y verificar que las opciones son compatibles con el kernel disponible:

```bash
mount -o ro,noload "$OLD_EXT4" /mnt/oldroot
mount -o ro,rescue=nologreplay,subvolid=5 "$DEST_MEMBER" /mnt/destination
mount -o ro,rescue=nologreplay,subvolid=5 "$ACTIVE_MEMBER" /mnt/active
mount -o ro "$ESP_DEVICE" /mnt/efi
```

Estos montajes evitan la reproducción del journal ext4 o tree log Btrfs; pueden omitir cambios pendientes de recuperación y no certifican integridad. Si una opción no es compatible o un montaje falla, detenerse y revisar la documentación; no quitar la protección para continuar a ciegas.

Identificar el subvolumen de la raíz activa, sin asumir su nombre. Comparar configuraciones de arranque, fstab y contenido de las instalaciones. Examinar datos exclusivos en etc, root, boot, usr/local, opt, var/lib y cualquier ruta relevante. No inferir obsolescencia por etiquetas, tamaños o fechas.

```bash
btrfs subvolume list /mnt/active
btrfs subvolume list /mnt/destination
cat /mnt/oldroot/etc/fstab
du -xhd1 /mnt/oldroot | sort -h
```

No publicar el contenido de configuraciones, logs privados ni identificadores de hardware.

### C. Diagnóstico y planificación

```bash
btrfs filesystem usage /mnt/destination
btrfs device stats /mnt/destination
btrfs balance status /mnt/destination
btrfs replace status /mnt/destination
btrfs scrub status /mnt/destination
```

Registrar identidad del destino, miembros físicos y lógicos, perfiles, capacidad bruta, espacio asignado y no asignado, libre estimado y errores. Verificar que no haya operaciones exclusivas en curso (también mediante la interfaz sysfs exclusive_operation cuando esté disponible). El porcentaje ocupado dentro de bloques asignados no equivale al porcentaje global del filesystem.

Decidir si reutilizar toda la partición candidata es preferible a modificar su geometría o mover otros datos. Estimar el aumento bruto de capacidad sin prometer que el espacio utilizable aumente exactamente en esa cantidad.

**Aprobación humana:** la candidata puede destruirse; el destino es el correcto; se han resuelto dependencias y respaldos; la operación no toca otros volúmenes.

### D. Preparación de escritura

Desmontar el candidato y el destino de inspección. Comprobar que no quedan montajes alternativos o consumidores del candidato.

```bash
umount /mnt/oldroot
umount /mnt/destination
mount -o rw,subvolid=5 "$DEST_MEMBER" /mnt/destination
findmnt --mountpoint /mnt/destination
lsblk -o NAME,PATH,SIZE,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINTS
btrfs filesystem show /mnt/destination
btrfs device stats /mnt/destination
```

Repetir las comprobaciones de identidad y concurrencia de la fase C inmediatamente antes de actuar. Verificar explícitamente que el montaje es RW, corresponde al UUID esperado, y que OLD_EXT4 sigue siendo la partición aprobada, desmontada, sin holders ni dependencias. Si falla una comprobación, no continuar.

### E. Incorporación manual irreversible

> ADVERTENCIA: la orden siguiente sobrescribe el filesystem que existía en OLD_EXT4 y puede realizar un descarte (TRIM) completo. No es posible deshacerla para recuperar la antigua instalación.

Únicamente después de aprobar todas las puertas de seguridad:

```bash
btrfs device add -f "$OLD_EXT4" /mnt/destination
```

La opción -f permite reemplazar la firma de filesystem existente. No repetir la orden automáticamente si falla o se interrumpe: examinar la topología efectiva y registros del kernel.

### F. Verificación en live

```bash
sync
btrfs filesystem show /mnt/destination
btrfs filesystem usage /mnt/destination
btrfs device stats /mnt/destination
btrfs subvolume list /mnt/destination
```

Criterios:
- El UUID del destino se conserva.
- Se incorpora exactamente un miembro, el aprobado.
- El aumento bruto es coherente con el tamaño del candidato.
- Se conservan perfiles y subvolúmenes; no hay miembros ausentes ni nuevos errores reportados.
- La partición candidata no tiene que recibir datos inmediatamente. Cero bytes de chunks asignados puede ser normal.
- Los límites de las particiones restantes no cambian.

Desmontar los montajes preparados durante la intervención, en orden y comprobando los errores. Reiniciar por la entrada activa, sin utilizar la entrada antigua.

### G. Verificación posarranque

En el sistema normal, definir DEST_MOUNT a partir del punto de montaje previamente verificado:

```bash
findmnt -T /
findmnt -T /home
findmnt --mountpoint "$DEST_MOUNT"
df -hT / /home "$DEST_MOUNT"
sudo btrfs filesystem show "$DEST_MOUNT"
sudo btrfs filesystem usage "$DEST_MOUNT"
sudo btrfs device stats "$DEST_MOUNT"
systemctl --failed
```

Comparar con los registros anteriores, verificar acceso a datos críticos, aplicaciones representativas y servicios que dependan del destino. Un sistema sin unidades fallidas no demuestra que todas las aplicaciones funcionen.

Retirar referencias de arranque obsoletas sólo si se identifica y verifica el gestor correspondiente. No regenerar GRUB ni modificar fstab indiscriminadamente. Estos ajustes son independientes.

### H. Scrub y cierre

Después de verificar que el sistema está estable, iniciar un scrub manual de todos los miembros del filesystem:

```bash
sudo btrfs scrub start "$DEST_MOUNT"
sudo btrfs scrub status "$DEST_MOUNT"
```

Esperar hasta que el estado sea finished. Un estado inicial sin estadísticas no equivale a éxito. Registrar duración, bytes procesados, errores y contadores posteriores:

```bash
sudo btrfs scrub status "$DEST_MOUNT"
sudo btrfs device stats "$DEST_MOUNT"
```

El scrub RW puede reparar bloques cuando existe una copia válida. No sustituye un backup, no es un fsck exhaustivo y no valida el contenido de archivos sin checksums, como ciertos archivos NOCOW.

No iniciar un balance global por defecto. La ampliación del pool y la redistribución de chunks son operaciones distintas.

## 4. Criterios de aceptación

| Control | Evidencia mínima |
|---|---|
| Identidad | PARTUUID candidato y UUID destino verificados antes/después |
| Topología | N → N+1 miembros; ningún miembro ausente |
| Capacidad | Aumento bruto coherente; estimación libre registrada |
| Perfiles | Sin cambio no autorizado |
| Arranque | Raíz activa y montajes esperados |
| Operación | Sin nuevas incidencias de servicios; pruebas funcionales según alcance |
| Integridad | Scrub finalizado sin errores reportados; contadores comparados |
| Privacidad | Evidencia privada separada de la documentación pública |

Estados sugeridos: BLOCKED (precondición no satisfecha), FAILED (error observado), PARTIAL (una fase pendiente), PASS (todos los controles aplicables documentados). Nunca convertir una ausencia de evidencia en PASS.

## 5. Recuperación ante incidencias

- Antes de la incorporación: detenerse, registrar el diagnóstico y desmontar de forma segura.
- Después de la incorporación: no asumir que existe rollback. La raíz ext4 puede haberse destruido mediante sobrescritura y TRIM.
- Si el sistema no arranca, usar el medio live para comprobar los miembros, montajes, configuración de arranque y logs. No iniciar reparaciones destructivas sin diagnóstico.
- Si aparecen errores de scrub o de E/S, preservar evidencia, proteger respaldos y evaluar la salud física. No borrar contadores ni ejecutar --repair como respuesta rutinaria.
- Retirar el nuevo miembro es otra operación de Btrfs, exige capacidad y perfiles compatibles y no recupera el filesystem anterior.

## 6. Especificación del helper (propuesta)

Nombre tentativo: pharmakon-storage. La primera versión será un asistente no destructivo, no un ejecutor automático.

| Subcomando conceptual | Función |
|---|---|
| inspect | Inventario, dependencias, identidad, capacidad y salud |
| plan | Candidatos, estimaciones, checklist y bloqueos |
| verify | Comparación del plan con un nuevo inventario y comprobaciones posoperatorias |
| report | Exportación de resultado privado y versión publicable redactada |

El helper no montará dispositivos, iniciará scrub, ejecutará device add, eliminará archivos o cambiará la GPT. No tendrá --apply en esta versión. Los informes se escribirán en una ubicación explícita ajena a los dispositivos objetivo.

Contrato de datos conceptual:

- schema_version, operation_id, tool_versions.
- candidate: identidad persistente, filesystem, bytes, montajes, consumidores.
- destination: identidad, miembros, perfiles, capacidad, errores y operaciones.
- boot_evidence: dependencias, verificaciones y asuntos no resueltos.
- data_disposition: respaldo verificado o descarte aprobado.
- checks: identificador, fase, estado PASS/FAIL/UNKNOWN, evidencia.
- result: comparación antes/después, scrub, desviaciones y pruebas de arranque.

Usar números en bytes en los datos estructurados. Resolver identidades de nuevo antes de generar una recomendación; invalidar el plan si cambia la topología. No parsear únicamente cantidades humanizadas ni ejecutar comandos construidos mediante eval.

## 7. QA y validación

La operación de referencia se completó en un sistema real, desde un entorno live hasta el arranque normal; el nuevo miembro permaneció integrado y el scrub finalizó sin errores reportados. Esto respalda la viabilidad del flujo manual en el alcance descrito, no certifica el helper ni todas las topologías posibles. Las pruebas funcionales específicas de aplicaciones y cualquier evidencia no registrada permanecen fuera de esta declaración.

Pruebas propuestas:
- Fixtures sintéticas o anonimizadas de inventario y estados de Btrfs.
- Cambios de nombres de dispositivos; UUID o PARTUUID discrepantes; candidato activo, montado o miembro del destino; referencias de arranque ambiguas.
- Miembros ausentes, errores de dispositivo, operaciones en curso, perfiles no contemplados, permisos insuficientes y comandos fallidos.
- Plan obsoleto, resultados incompletos, scrub pendiente/cancelado/con errores y comprobación de falsos positivos.
- Pruebas de integración con imágenes de disco desechables y dispositivos loop dentro de una VM aislada. Nunca usar discos físicos del operador como fixtures.
- Verificar que ningún informe público contenga nombres de máquinas o usuarios, rutas privadas, UUID reales, seriales, datos de capacidad concretos, fechas de la intervención, credenciales ni logs sin redactar.

## 8. Integración en PHARMAKON

Ruta propuesta: docs/protocols/btrfs-reclaim.md.

1. Incorporar y revisar este documento.
2. Implementar inspect y fixtures.
3. Implementar plan y verify con puertas de seguridad.
4. Implementar report con redacción de datos por defecto.
5. Ensayar en VM y documentar compatibilidad y límites.

El procedimiento no demuestra compatibilidad universal con Secure Boot ni con otras distribuciones, kernels, configuraciones de arranque o perfiles Btrfs. Una futura ejecución asistida necesitará diseño y validación separados.

## Referencias

- [btrfs-device(8)](https://btrfs.readthedocs.io/en/latest/btrfs-device.html)
- [btrfs-scrub(8)](https://btrfs.readthedocs.io/en/latest/btrfs-scrub.html)
- [Opciones de montaje Btrfs](https://btrfs.readthedocs.io/en/latest/btrfs-man5.html)
- [Balance Btrfs](https://btrfs.readthedocs.io/en/stable/Balance.html)
- [SystemRescue](https://www.system-rescue.org/)
