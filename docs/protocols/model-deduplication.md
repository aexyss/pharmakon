# Verificar un GGUF importado en Ollama

**ID** `storage.models.deduplicate` · **Versión** 0.1 · **Riesgo** medio durante la prueba y alto al retirar el archivo.

Un modelo puede compartir pesos con varias etiquetas. La suma de tamaños de `ollama list` puede sobreestimar la ocupación. El único candidato de este protocolo es un GGUF externo cuya procedencia se conoce. Dejar intacto el almacén administrado por Ollama.

## Identificar y comparar

Usar el host que almacena el modelo. En Bash, definir `MODEL` con la etiqueta y `GGUF` con la ruta absoluta del archivo descargado. Revisar todas las líneas FROM y asignar `BLOB` sólo si se identificó el archivo correcto.

```bash
ollama show --modelfile "${MODEL:?falta la etiqueta}" | grep '^FROM '
stat -c '%d %i %h %s %b %n' -- "${GGUF:?falta el original}" "${BLOB:?falta el blob}"
cmp -- "$GGUF" "$BLOB"
echo "$?"
```

Rechazar symlinks y archivos no regulares. Si coinciden dispositivo e inodo, ambas rutas designan el mismo archivo. Si difieren, exigir `cmp` con salida 0. El código 1 indica diferencia y un valor mayor indica error. Los reflinks, snapshots y enlaces adicionales pueden limitar el ahorro.

## Aislar y probar

1. Revisar archivos abiertos con `lsof` y buscar el nombre en recetas, servicios y configuraciones de otros consumidores. Registrar la procedencia y cómo volver a importar. Una referencia en un Modelfile afecta a futuras reconstrucciones.
2. Confirmar que se puede interrumpir el modelo. Descargarlo de memoria con `ollama stop "$MODEL"` y comprobar `ollama ps`.
3. Conservar el original bajo otro nombre en el mismo directorio. Ejecutar la prueba sólo si se confirma el cambio.

```bash
(
  set -eu
  hold="${GGUF:?}.pre-retirement"
  test -f "$GGUF" && test ! -L "$GGUF" || exit 1
  test ! -e "$hold" && test ! -L "$hold" || exit 1
  mv -T -n -- "$GGUF" "$hold"
  test ! -e "$GGUF" && test -f "$hold" || exit 1
  ollama run "${MODEL:?}" 'Responde con una frase breve.'
  ollama ps
)
```

Verificar respuesta y etiqueta. Si falla, detener el ensayo y devolver el archivo con `mv -T -n` después de confirmar que la ruta original sigue libre. Verificar que el archivo volvió. Resolver cualquier colisión manualmente.

## Cierre

Repetir `cmp` entre el archivo apartado y el blob. Sólo tras revisar otros consumidores y aceptar la pérdida de la copia de importación, retirar interactivamente ese archivo exacto. Medir `df`, listar modelos y repetir una carga en frío. Una etiqueta registrada por sí sola no prueba inferencia.

**Caso anonimizado.** Tres etiquetas compartían dos referencias FROM. En otro modelo, el GGUF externo y el blob tenían inodos distintos y contenido idéntico. La inferencia funcionó con el original apartado. Tras el borrado se verificaron registro y espacio, sin segunda inferencia documentada.
