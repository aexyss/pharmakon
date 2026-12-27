# PHARMAKON — Monitorización preventiva de almacenamiento

- ID: `storage.watch`
- Versión: 0.1
- Estado: especificación de diseño; monitor, timer y notificaciones no implementados.
- Alcance: Linux, modo portátil de diagnóstico y modo persistente opcional.
- Riesgo: bajo en lectura; proteger rutas e informes privados.

## 1. Objetivo

Detectar presión de capacidad, pérdida de montajes y crecimiento inusual antes de una emergencia. Separar observación de remediación. No ejecutar limpiezas, balances, scrub ni modificar configuraciones de aplicaciones.

## 2. Modelo

Una muestra por filesystem configurado, no por cada bind mount. Identidad por filesystem/UUID cuando disponible y comprobación de punto de montaje esperado. Registrar bytes totales, disponibles al usuario, usados según el proveedor, porcentaje, inodos cuando sean relevantes, timestamp UTC y estado de medición. Los recursos Btrfs multidispositivo deben contarse como un solo filesystem. Las cifras especializadas de Btrfs se mantienen separadas de los datos de df.

No usar una ruta que cayó en el filesystem padre al desaparecer un montaje; emitir MISSING o MISMATCH. No interpretar datos ausentes como cero.

## 3. Procedimiento de referencia

```bash
findmnt --mountpoint "$MOUNT"
df -B1 --output=source,fstype,size,used,avail,pcent,target "$MOUNT"
df -i "$MOUNT"
```

MOUNT es un montaje verificado. Los ejemplos son para inspección; el futuro helper preferirá interfaces estructuradas y funciones que devuelvan números en bytes. La medición de directorios con du será opcional, menos frecuente y con tiempo acotado; no realizar escaneo completo cada cinco minutos.

## 4. Política configurable

Valores iniciales sugeridos, no universales:

- muestra ligera cada 15 minutos;
- inspección profunda manual o una vez al día;
- advertencia 80%, crítico 90%;
- piso de capacidad disponible en bytes configurado por volumen;
- crecimiento rápido: diferencia positiva en bytes entre muestras comparables, con ventana definida y umbral configurable;
- histéresis y deduplicación para evitar alertas repetitivas;
- retención de historial 30 días, con rotación y límite de tamaño.

Una disminución o expansión de la capacidad requiere recalcular referencias; no tratarla automáticamente como crecimiento de archivos. Las muestras muy separadas, las identidades distintas y los fallos se marcan como no comparables.

## 5. Arquitectura y futura interfaz

| Comando conceptual | Función |
|---|---|
| `pharmakon-storage watch sample` | Consulta instantánea sin modificar el sistema objetivo |
| `... watch status` | Última lectura y severidad |
| `... watch history` | Tendencia por identidad |
| `... watch report` | Informe local redactable |

Propuesta de implementación: CLI independiente de la distro, adaptador Linux para medición, salida JSON versionada y almacenamiento atómico con lock para evitar concurrencia. Configuración de usuario separada del repo. Un timer de systemd opcional llama al CLI; no requerir daemon permanente. No ejecutar como root salvo una medición autorizada que realmente lo necesite. El monitor debe funcionar sin ntfy; las notificaciones son un adaptador opcional que sólo transmite etiqueta, severidad y cifras aprobadas. No enviar tokens ni rutas privadas a logs o repositorios.

Salida conceptual por muestra: schema_version, timestamp_utc, volume_id, mount_state, total_bytes, available_bytes, used_bytes, usage_percent, inode_status, delta_bytes, elapsed_seconds, severity, reasons, errors.

Estados: OK, WARN, CRITICAL, MISSING, UNKNOWN. Propuesta de códigos de salida documentados al implementar; distinguir presión observada de fallo de la herramienta.

## 6. Criterios de aceptación y pruebas

- Ausencia de cambios en los volúmenes monitorizados.
- Medidas reproducibles, identidades estables y datos válidos.
- Detección de montaje desaparecido sin estadísticas falsas de la raíz.
- Duplicados por bind/subvolumen, volúmenes redimensionados, ext4 con reserva, Btrfs con compresión, inodos agotados, errores de permiso, salto de reloj, falta de red.
- Alertas en transiciones, recuperación e histéresis; notificación fallida sin perder muestra.
- Historial con tamaño acotado incluso en volumen casi lleno; escribir estado fuera de los volúmenes en riesgo cuando sea posible.
- Pruebas unitarias con muestras sintéticas, integración en temporales y pruebas manuales en al menos dos configuraciones.

## 7. Límites

No predice fallos físicos, no sustituye backups, SMART ni scrub. Un porcentaje estable no garantiza salud. No se declara validado hasta ejecutar pruebas reales del CLI y el timer.
