# Arquitectura propuesta para los helpers de almacenamiento

La primera versión propuesta asiste al operador de Linux. Los [protocolos manuales](../protocols/protocol-index.md) siguen siendo utilizables sin instalar componentes de PHARMAKON.

## Flujo de información

1. **Inspección.** Resolver el montaje efectivo y sus dispositivos físicos. Recoger capacidad, espacio disponible, inodos y consumidores. Conservar errores por sonda.
2. **Plan.** Relacionar cada candidato con sus consumidores, evidencia, riesgo, espacio estimado y método de recuperación. Distinguir tamaño aparente, bloques asignados y espacio recuperable desconocido.
3. **Verificación.** Repetir la inspección después de la intervención manual. Comprobar invariantes, funcionamiento de la aplicación y persistencia por separado.

Los adaptadores para Btrfs, Steam, Flatpak, Ollama y Docker aportan controles específicos. Si una dependencia falta, el informe indica qué quedó sin comprobar. El [monitor](../protocols/storage-watch.md) podría reutilizar la inspección sin invocar operaciones de mantenimiento.

## Ejemplo sintético de intercambio

```json
{
  "schema_version": 1,
  "protocol": "storage.data-relocation",
  "phase": "verify",
  "status": "PARTIAL",
  "checks": {
    "content": "PASS",
    "mount": "PASS",
    "application": "PASS",
    "after_reboot": "UNKNOWN"
  },
  "reclaimed_bytes": null
}
```

El ejemplo describe una migración que aún conserva el origen. No atribuir ahorro hasta medirlo. Si el reinicio es requisito para retirar el origen, esa retirada permanece bloqueada.

## Pruebas propuestas

Crear árboles sintéticos con espacios en los nombres, symlinks y enlaces duros. Modificar un archivo sin cambiar su tamaño, simular un volumen ausente y denegar acceso a un subárbol. Esperar detección de la diferencia, bloqueo por montaje incorrecto e inventario parcial respectivamente. Reservar las pruebas de particionado para discos virtuales desechables.
