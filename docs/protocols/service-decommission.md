# PHARMAKON — Auditoría y retirada de identidades y servicios

- ID: `system.service-decommission`
- Versión: 0.1
- Estado: limpieza puntual de identidad/ACL observada; auditoría integral de servicios y contenedores pendiente de validación.
- Alcance: Linux con NSS, POSIX ACL, systemd; Docker opcional.
- Riesgo: medio/alto en remediación. La inspección es no destructiva.

## 1. Objetivo

Determinar qué queda de usuarios, agentes, servicios y entornos retirados, conservar información importante y retirar permisos o componentes sólo tras demostrar que no tienen consumidores activos. No equiparar volumen sin uso aparente con datos prescindibles.

## 2. Inventario de identidad

Seleccionar nombre, UID, GID conocidos de registros autorizados. Confirmar asignación actual mediante NSS; los identificadores pueden reutilizarse o coincidir con identidades de contenedores (por ejemplo Android). No tomar un UID aislado como prueba de procedencia.

Ejemplos Bash, ACCOUNT, OLD_UID, OLD_GID y MOUNT definidos por el operador:

```bash
getent passwd "$ACCOUNT"
getent passwd "$OLD_UID"
getent group "$OLD_GID"
ps -eo uid,gid,pid,comm
sudo find "$MOUNT" -xdev \( -uid "$OLD_UID" -o -gid "$OLD_GID" \) -printf '%U:%G %p\n'
```

Inspeccionar ACL de rutas relevantes con `getfacl -n -p` y, si se autoriza, recorrido físico sin seguir symlinks. Incluir entradas default, grupos, sudoers, polkit, claves SSH, subuid/subgid y referencias a cuentas en configuración. No publicar contenido de credenciales, tokens o configuraciones; los archivos históricos no equivalen a configuración activa.

## 3. Auditoría de servicios y almacenamiento

```bash
systemctl list-units --all
systemctl list-unit-files
systemctl --user list-units --all
systemctl --user list-unit-files
systemctl list-timers --all
```

Comprobar también sockets, timers de usuario, procesos y dependencias. El ámbito de usuario sólo cubre la sesión consultada; no implica auditoría de todos los usuarios.

Para Docker, si el daemon y el contexto local están confirmados y el operador tiene permisos:

```bash
docker context show
docker info --format '{{.DockerRootDir}}'
docker ps -a --format '{{.Names}} {{.Image}} {{.Status}}'
docker system df -v
docker volume ls
```

Por contenedor seleccionado, inspeccionar exclusivamente los mounts y etiquetas relevantes, sin imprimir env ni archivos de secretos. Identificar bind mounts, volúmenes, imágenes compartidas, logs, compose, backups, modelos y bases de datos. El espacio reportado por Docker no representa necesariamente todos los bind mounts. Relacionar cada recurso con su servicio y consumidor.

## 4. Plan de descomisionamiento

Clasificar cada elemento: ACTIVE, RETAIN, MIGRATE, RETIRE_CANDIDATE o UNKNOWN. Para retirar, exigir evidencia de que no hay dependencias activas, decisión de conservación de datos, respaldo verificable cuando sea necesario, prueba funcional de servicios vecinos y rollback.

- Revocar sólo la ACL específica confirmada; conservar las demás entradas y su máscara apropiada. Registrar ACL antes/después.
- Reasignar archivos sólo tras confirmar propiedad y finalidad; usar propietario esperado y rutas explícitas. No chown global ni eliminación de todos los archivos de un UID.
- Para servicios, separar detener/deshabilitar de desinstalar y borrar estado persistente.
- Para contenedores, no usar prune global, ni docker compose down -v ni borrar volúmenes automáticamente. Un volumen sin contenedor activo puede ser un respaldo o contener datos de un servicio detenido.
- Si hay una cuenta inexistente con archivos históricos, no recrearla para facilitar la limpieza; resolver cada caso.
- Las decisiones de escritura se hacen manualmente y por componente, con respaldo y rollback propios. El protocolo no prescribe eliminación en masa.

## 5. Verificación

Repetir inventario de cuentas, ACL, propietarios, unidades, consumidores y espacio. Confirmar montajes, servicios vecinos y datos conservados. Registrar excepciones justificadas (p. ej. identidades numéricas internas a un contenedor). No borrar archivos históricos únicamente por mencionar el nombre del usuario retirado.

## 6. Helper futuro

Propuesta: `pharmakon-system decommission inspect`, `plan`, `verify`. Primera versión sólo lectura, informe privado y vista anonimizada. Datos: identidad, scope, resource_type, ownership, consumers, evidence, classification, disposition, rollback, result. No eliminar usuarios, ACL, archivos, servicios ni contenedores automáticamente.

QA: UID reutilizado, UID coincidente en namespace, ACL default, proceso con otra identidad, servicio detenido con volumen importante, daemon no accesible, contexto Docker remoto, bind mount compartido, credencial presente en salida, alcance incompleto.

Evidencia: se observaron archivos y permisos nominales residuales después de retirar una cuenta; se corrigieron selectivamente y se preservaron propietarios de un entorno aislado. No se ha validado aún una retirada integral de infraestructura.

Referencias:
- https://docs.docker.com/reference/cli/docker/system/df/
- https://docs.docker.com/engine/storage/bind-mounts/
- Manuales locales getent(1), find(1), getfacl(1), setfacl(1), systemctl(1).
