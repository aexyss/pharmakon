# Migrar prefijos de Steam y Proton

**ID** `storage.steam.relocation` · **Versión** 0.1 · **Riesgo** alto al modificar montajes o retirar el origen.

Usar cuando una biblioteca mantiene los juegos en otro volumen pero sus prefijos siguen creciendo en HOME. Un prefijo puede contener partidas locales, ajustes y dependencias. Tratarlo como dato persistente. Gestionar `shadercache` por separado.

## Inventario y copia

1. En Steam, identificar las bibliotecas y elegir un juego ya configurado con una partida conocida. Anotar en privado su ID y la ruta de su prefijo.
2. Examinar cada `steamapps/compatdata` con `findmnt -T` y `findmnt --mountpoint`. Registrar origen, raíz interna, opciones y montaje padre. Dos enlaces al mismo origen representan un único conjunto de datos. No fusionar árboles independientes aunque compartan IDs.
3. Cerrar Steam, juegos y procesos de Proton asociados. Revisar `pgrep -aif 'steam|proton|pressure-vessel|wineserver'` localmente. Identificar los procesos ajenos antes de intervenir.
4. Aplicar las secciones A y B de [reubicación](data-relocation.md) al origen real. El destino debe admitir enlaces simbólicos, permisos y escritura por el usuario. Conservar una copia de partidas independiente.

## Cambiar los montajes

Respaldar `/etc/fstab` con metadatos y un nombre nuevo. Editar únicamente el origen de cada bind afectado y sus dependencias. Ejemplo sintético para dos bibliotecas que ya compartían prefijos, con volúmenes padre montados por systemd.

```fstab
/srv/data/prefixes /srv/data/games/steamapps/compatdata none bind,x-systemd.requires-mounts-for=/srv/data 0 0
/srv/data/prefixes /mnt/library/steamapps/compatdata none bind,x-systemd.requires-mounts-for=/srv/data,x-systemd.requires-mounts-for=/mnt/library 0 0
```

Revisar el diff y ejecutar `sudo findmnt --verify --verbose`. Resolver errores y evaluar avisos antes de continuar. Ejecutar `sudo systemctl daemon-reload`. Para cada bind previo, definir `BIND` con el destino exacto verificado y ejecutar por separado en Bash.

```bash
findmnt --mountpoint "${BIND:?falta el destino del bind}"
sudo umount -- "$BIND" && sudo mount -- "$BIND"
findmnt --mountpoint "$BIND" -o TARGET,SOURCE,FSROOT,FSTYPE,OPTIONS
```

Detenerse si el destino está ocupado, falta un volumen o el origen efectivo difiere. No iniciar Steam con una biblioteca parcialmente montada. La recarga de systemd por sí sola no cambia los binds activos.

## Prueba y reversión

Abrir el juego de control. Con su PID confirmado, consultar únicamente las variables necesarias.

```bash
tr '\0' '\n' < "/proc/${PID:?falta el PID}/environ" | grep -E '^(STEAM_COMPAT_DATA_PATH|WINEPREFIX)='
```

Correlacionar la ruta con el montaje y comprobar la partida. Ante namespaces distintos, verificar la vista del proceso. Repetir tras reiniciar antes de declarar persistencia. Si falla, cerrar escritores, conservar cambios nuevos, restaurar las entradas anteriores, recargar systemd y remontar cada bind. Verificar los orígenes antes de reabrir.

**Caso anonimizado.** Dos destinos resolvieron al mismo subvolumen. Un juego arrancó con las variables esperadas. Quedaron pendientes la cobertura de todos los juegos y la prueba de arranque en frío.
