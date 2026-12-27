# Decisiones de seguridad y privacidad

## Cuándo detener una intervención

| Señal | Decisión |
|---|---|
| Volumen ausente, identidad distinta o ruta ambigua | Bloquear cualquier escritura y resolver la identidad |
| Escritor activo o inventario incompleto | Detener la transición que necesita datos estables |
| Comparación divergente | Preservar ambos árboles e investigar cambios |
| Aplicación escribe en otra ruta | Revertir la redirección tras conservar los datos nuevos |
| Retirada de la última copia independiente | Evaluar la política de respaldo y registrar el riesgo antes de autorizar |
| Operación irreversible | Identificar el objeto exacto, pérdida esperada y vía de recuperación antes de ejecutar |

Los controles individuales admiten `PASS`, `FAIL` y `UNKNOWN`. El resultado global es `BLOCKED` si falta una condición crítica previa, `FAILED` si falla una operación o prueba requerida, `PARTIAL` si queda evidencia secundaria pendiente y `PASS` si se cumplen los criterios del alcance declarado. Una prueba funcional de una aplicación no cubre las demás.

## Registro privado y publicación

Guardar fuera del repositorio los identificadores de discos, rutas reales, archivos de configuración, horas exactas y trazas. Para publicar, redactar un resumen nuevo que conserve las relaciones relevantes, por ejemplo dos particiones del mismo disco. Usar nombres sintéticos y omitir usuarios, direcciones, tokens, títulos personales, huellas reales y listados de procesos. Revisar también nombres de archivos y el diff preparado.

## Recuperación

Antes del cambio, registrar el estado que debe restablecerse y cómo comprobarlo. Si hubo escrituras después del cambio, preservar ambas versiones y resolver conflictos antes de regresar al origen. Tras una destrucción irreversible, documentar qué respaldo permite restaurar y cuándo se probó. No prometer reversión por renombrado después de borrar el original.
