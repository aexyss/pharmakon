# PHARMAKON — Catálogo de protocolos y límites de automatización

Versión del catálogo: 0.1. Documentos de diseño y operación manual. No implica una nueva release de software.

| ID | Documento | Madurez |
|---|---|---|
| storage.btrfs.reclaim | [btrfs-reclaim.md](btrfs-reclaim.md) | Manual validado en referencia |
| storage.home.audit | [storage-audit.md](storage-audit.md) | Manual observado |
| storage.data-relocation | [data-relocation.md](data-relocation.md) | Manual observado en casos específicos |
| storage.cache-relocation | [cache-relocation.md](cache-relocation.md) | Redirección observada; retención pendiente |
| storage.steam.relocation | [steam-relocation.md](steam-relocation.md) | Montajes y ejecución de un juego observados |
| storage.backup.retirement | [backup-retirement.md](backup-retirement.md) | Comparación y retirada observadas |
| storage.models.deduplicate | [model-deduplication.md](model-deduplication.md) | Inferencia con original apartado |
| storage.containers.audit | [container-audit.md](container-audit.md) | Inventario sin poda |
| storage.watch | [storage-watch.md](storage-watch.md) | Diseño |
| system.service-decommission | [service-decommission.md](service-decommission.md) | Validación parcial; auditoría integral pendiente |

## Diseño

- [Arquitectura y casos de prueba](../design/architecture.md)
- [Seguridad, recuperación y anonimización](../design/safety-model.md)

## Convenciones de implementación

- El protocolo define qué y por qué; el helper define cómo asistir; el operador conserva la decisión sobre escrituras.
- Separar inspect, plan y verify. Primera versión sólo lectura, salvo escritura explícita del informe a un destino seguro. Los scripts de mantenimiento con efectos persistentes son otra fase.
- Controles críticos FAIL o UNKNOWN bloquean cualquier recomendación de ejecución. Los estados globales son PASS, PARTIAL, BLOCKED, FAILED.
- Usar identidades persistentes, argumentos explícitos, datos estructurados en bytes y timestamps UTC. No usar eval, rutas fijadas a una máquina personal ni autodetección destructiva.
- Revalidar identidad, capacidad, permisos, consumidores y concurrencia antes de modificar.
- Registrar evidencias privadas y exportar una versión redactada para publicación. Nunca incluir secretos, nombres de usuario, seriales, rutas personales, entornos de procesos completos o logs sin revisión.
- Fixtures sintéticas y pruebas sobre temporales o discos virtuales desechables preceden a pruebas reales.
- No etiquetar como validado lo que no se ha ejecutado. La validez del procedimiento manual no demuestra la del helper.

## Secuencia de desarrollo propuesta

1. Núcleo de inventario común para storage-audit y storage-watch: identidad de montaje, bytes, errores y exportación JSON.
2. Verificadores de reubicación; comprobación de contenido, montajes y persistencia.
3. Planificador de retirada de identidades/servicios con informes privados.
4. Adaptadores de caché por aplicación; retención y límites como políticas explícitas y revisables.
5. Integración opcional con systemd y ntfy, independiente del núcleo portátil.
6. Automatizaciones de escritura sólo después de pruebas, revisión y decisión explícita sobre su alcance.

El repositorio puede mantener su estructura actual `scripts/linux/`, `docs/protocols/`, `tests/`. No se crean aún ejecutables ni se fija el lenguaje definitivo: Bash es adecuado para orquestación simple; Python puede ser más apropiado para contratos JSON, estado histórico y pruebas complejas.
