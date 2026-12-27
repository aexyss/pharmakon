# Retirada de respaldos temporales

**ID** `storage.backup.retirement` · **Versión** 0.1 · **Riesgo** alto. La retirada puede eliminar la última copia independiente.

## Decisión previa

Leer el inventario y la condición de caducidad. Separar datos copiados, exclusiones conocidas y evidencias únicas como tablas de particiones o configuraciones anteriores. Identificar quién autoriza la retirada y qué versiones deben conservarse.

```bash
findmnt -T "${BACKUP:?falta el respaldo}"
findmnt -T "${CURRENT:?falta el destino de contraste}"
lsblk -o NAME,TYPE,PKNAME,SIZE,MOUNTPOINTS
```

Identificar los discos físicos de todas las rutas, incluidos todos los miembros Btrfs. Un snapshot puede ayudar ante borrado accidental y perderse junto con el volumen. Registrar qué copia sobreviviría a la pérdida de cada disco.

## Comprobar cobertura

Con escritores detenidos y montajes verificados, definir dos directorios homólogos existentes. Comparar desde la copia hacia el árbol que se conservará. Repetir por cada elemento del inventario. Para archivos individuales usar `cmp` con ambas rutas exactas.

```bash
rsync --recursive --links --checksum --dry-run --itemize-changes --stats -- \
  "${BACKUP_TREE:?falta el árbol de respaldo}/" "${CURRENT_TREE:?falta el árbol actual}/"
echo "$?"
```

Exigir salida 0, sin errores ni diferencias itemizadas. Un código 0 también puede acompañar una simulación con cambios. Los archivos adicionales del destino son admisibles. Una versión distinta puede ser valiosa aunque sea anterior. Este control no certifica ACL, atributos extendidos, topología de enlaces duros ni restauración funcional. Si importan, ampliar la verificación y probar una restauración aislada.

## Autorizar y cerrar

- **Bloquear** ante archivos únicos sin preservar, origen dudoso, comparación incompleta o política de copias incumplida.
- **Aplazar** si se perdería redundancia necesaria. Crear y verificar otra copia independiente antes de continuar.
- **Retirar** sólo los elementos revisados, tras confirmar el riesgo residual, los montajes anidados y la ausencia de cambios desde la comparación. Evitar comodines y conservar el expediente técnico.
- Medir espacio real con `df` y revisar los elementos restantes. Después del borrado, la recuperación depende de las copias supervivientes.

**Caso anonimizado.** Los árboles comparados coincidían. Dos destinos de un subconjunto compartían dispositivo físico. Se conservaron los archivos técnicos y se retiró una copia en otro disco. Se redujo la redundancia. No se acreditó una restauración externa.
