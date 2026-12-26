#!/usr/bin/env bash

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <mountpoint>"
  exit 1
fi

TARGET="$(realpath -e -- "$1")"

if [[ "$TARGET" == "/" ]] ||
  ! mountpoint -q -- "$TARGET"; then
  echo "Error: invalid mountpoint."
  exit 1
fi

PARTITION="$(findmnt -nro SOURCE --mountpoint "$TARGET")"
FILESYSTEM="$(findmnt -nro FSTYPE --mountpoint "$TARGET")"

if [[ "$FILESYSTEM" != "exfat" ]]; then
  echo "Error: this version requires exFAT."
  exit 1
fi

PARENT="$(lsblk -dnro PKNAME "$PARTITION")"

if [[ -z "$PARENT" ]]; then
  echo "Error: parent disk not identified."
  exit 1
fi

DISK="/dev/$PARENT"

if [[ "$(lsblk -dnro TRAN "$DISK")" != "usb" ]]; then
  echo "Error: target is not a USB device."
  exit 1
fi

LABELS="$(lsblk -nr -o LABEL "$DISK")"

if ! grep -Fxq VTOYEFI <<<"$LABELS"; then
  echo "Error: Ventoy partition not detected."
  exit 1
fi

echo "Initializing PHARMAKON at $TARGET"

mkdir -p -- "$TARGET"/{boot/{linux,windows,rescue,diagnostics,backup},toolkit/{linux,windows},documentation/{protocols,cheatsheets,machines},scripts,drivers,logs,transfer,ventoy}

echo "PHARMAKON initialized successfully."
