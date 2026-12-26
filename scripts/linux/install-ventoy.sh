#!/usr/bin/env bash

set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <usb-device> [--apply]"
  exit 1
fi

if [[ $# -eq 2 && "$2" != "--apply" ]]; then
  echo "Error: unknown option."
  exit 1
fi

DISK="$(realpath -e -- "$1")"
MODE="${2:-preview}"

if [[ ! -b "$DISK" ]]; then
  echo "Error: invalid block device."
  exit 1
fi

TYPE="$(lsblk -dnro TYPE "$DISK")"
TRANSPORT="$(lsblk -dnro TRAN "$DISK")"

if [[ "$TYPE" != "disk" || "$TRANSPORT" != "usb" ]]; then
  echo "Error: target must be a USB disk."
  exit 1
fi

lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,FSTYPE,MOUNTPOINTS "$DISK"

if [[ "$MODE" != "--apply" ]]; then
  echo
  echo "Preview mode. No changes were made."
  echo "Use --apply to request installation."
  exit 0
fi

MOUNTS="$(lsblk -nr -o MOUNTPOINTS "$DISK")"
TYPES="$(lsblk -nr -o TYPE "$DISK")"

if [[ -n "${MOUNTS//[[:space:]]/}" ]]; then
  echo "Error: mounted partitions detected."
  exit 1
fi

if grep -Evx 'disk|part' <<<"$TYPES"; then
  echo "Error: unexpected block device mappings."
  exit 1
fi

VENTOY="$(command -v ventoy || command -v Ventoy2Disk.sh || true)"

if [[ -z "$VENTOY" ]]; then
  echo "Error: Ventoy is not installed."
  exit 1
fi

IDENTITY="$(lsblk -dnro MAJ:MIN,SERIAL "$DISK")"

echo
echo "WARNING: Installation will erase data on $DISK."
read -r -p "Type INSTALL $DISK to continue: " CONFIRM

if [[ "$CONFIRM" != "INSTALL $DISK" ]]; then
  echo "Operation cancelled."
  exit 1
fi

if [[ "$(lsblk -dnro MAJ:MIN,SERIAL "$DISK")" != "$IDENTITY" ]]; then
  echo "Error: device identity changed."
  exit 1
fi

MOUNTS="$(lsblk -nr -o MOUNTPOINTS "$DISK")"

if [[ -n "${MOUNTS//[[:space:]]/}" ]]; then
  echo "Error: device was mounted during confirmation."
  exit 1
fi

sudo "$VENTOY" -i -L PHARMAKON "$DISK"
