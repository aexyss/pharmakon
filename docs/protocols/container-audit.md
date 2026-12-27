# Auditoría de almacenamiento de Docker

**ID** `storage.containers.audit` · **Versión** 0.1 · **Alcance** inventario de solo lectura. Usar un contexto Docker autorizado y verificar a qué host corresponde.

## Medición

```bash
docker context show
docker info --format '{{.DockerRootDir}}'
docker system df -v
docker ps -a --size
docker volume ls
docker buildx ls
docker buildx du
```

Registrar el constructor seleccionado. Si Buildx falta o consulta otro host, marcar la caché local como desconocida. Localizar la raíz de containerd en la configuración efectiva del servicio. Contrastar ambos directorios con `findmnt -T` y `du -xsh` en el host correcto. No sumar rutas anidadas ni modificar directamente los directorios internos.

## Atribución por consumidor

Para cada contenedor, incluso detenido, identificar los montajes sin volcar variables de entorno.

```bash
docker inspect --format '{{range .Mounts}}{{println .Type .Source "->" .Destination}}{{end}}' "${CONTAINER:?falta el contenedor}"
docker inspect --format '{{index .Config.Labels "com.docker.compose.project.config_files"}}' "$CONTAINER"
```

| Recurso | Qué comprobar antes de proponer cambios |
|---|---|
| Imagen | Tamaño exclusivo, referencias en Compose o tareas bajo demanda, disponibilidad de la versión y posibilidad de reconstrucción |
| Contenedor detenido | Cambios en su capa escribible, motivo de salida y procedimiento de recreación |
| Volumen sin enlaces | Propietario, función, contenido y prueba de restauración |
| Bind | Ruta real del host y política de respaldo independiente |
| Caché de compilación | Porción privada, capas compartidas y coste de reconstrucción |

## Interpretación y cierre

No sumar el tamaño virtual de los contenedores, las imágenes y la caché. Parte del contenido se contabiliza en varias vistas. Un volumen pequeño puede contener el único estado de una aplicación. Revisar los servicios del usuario y del sistema además de los proyectos Compose.

Entregar una lista de recursos, consumidores, evidencia y acción propuesta. Marcar como desconocido lo que no se pueda atribuir. La auditoría termina sin podas ni cambios de estado. Para una baja posterior consultar [retirada de servicios](service-decommission.md).

**Caso anonimizado.** La mayor parte de la caché se compartía con imágenes. Había contenedores detenidos y un volumen de base de datos sin contenedores asociados. Se conservaron todos. No se midió ahorro por poda.
