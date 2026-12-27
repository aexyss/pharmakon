# PHARMAKON

**Portable recovery and diagnostics for Linux operators**

[Guía de uso en español](docs/guides/getting-started.md) · [Protocol catalog](docs/protocols/protocol-index.md) · [Image manifest](manifests/tools.json)

PHARMAKON pairs a Ventoy USB with field-tested procedures for diagnosing storage problems and moving data safely. You can use the procedures on an installed Linux system, or take them offline with a live image when the installed system cannot boot.

**v0.1.0 · Genesis · Early development.** Two Bash scripts prepare the USB. The operator selects the recovery image, verifies it, copies it and runs each procedure manually. The repository ships documentation, scripts and a manifest. Supply your own images.

## Start with a storage check

On Linux, these commands show which filesystem holds your home directory, how much space remains and which top-level directories use it. They only read system state.

```bash
findmnt -T "$HOME"
df -hT "$HOME"
du -xhd1 "$HOME" | sort -hr | head -n 12
```

If the mount differs from what you expected, investigate it before moving files. If the totals disagree, the [storage audit](docs/protocols/storage-audit.md) covers nested mounts, open files and other common causes.

## Choose a workflow

| Goal | Start here |
|---|---|
| Prepare a bootable USB or update its offline docs | [Step-by-step tutorial](docs/guides/getting-started.md) |
| Move a directory and verify the copy | [Data relocation](docs/protocols/data-relocation.md) |
| Keep Proton prefixes accessible across libraries | [Steam and Proton](docs/protocols/steam-relocation.md) |
| Trace where a sandboxed app writes its cache | [Flatpak and cache relocation](docs/protocols/cache-relocation.md) |
| Check whether a temporary backup can be retired | [Backup retirement](docs/protocols/backup-retirement.md) |
| Investigate model duplicates or container storage | [Ollama](docs/protocols/model-deduplication.md) · [Docker](docs/protocols/container-audit.md) |
| Reuse a retired partition in Btrfs | [Btrfs reclaim](docs/protocols/btrfs-reclaim.md) — irreversible step |

The [catalog](docs/protocols/protocol-index.md) records the evidence and limits for each procedure. The [storage monitor](docs/protocols/storage-watch.md) and [helper architecture](docs/design/architecture.md) are designs. Automated recovery and scheduled cleanup are outside this version.

## What the scripts do

| Script | Input | Effect |
|---|---|---|
| [install-ventoy.sh](scripts/linux/install-ventoy.sh) | Whole USB disk | Previews the disk by default. Explicit `--apply` and confirmation invoke a locally installed Ventoy installer. **Installation erases data.** |
| [bootstrap.sh](scripts/linux/bootstrap.sh) | Mounted exFAT data partition | Checks the USB transport and a sibling `VTOYEFI` label, then creates the directory layout. Content is copied separately. |

Use the [tutorial](docs/guides/getting-started.md) for device selection, prerequisites, offline documentation, copy verification and a first boot test. Existing Ventoy users can skip installation.

## What has been tested

The [manifest](manifests/tools.json) records successful copy checks for CachyRyoku, Arch Linux, SystemRescue, Fedora KDE and KNOPPIX. All five entries still lack verified publisher authenticity. A local checksum can detect changes after a download. Use the publisher’s verification process before trusting an image.

On one x86-64 UEFI machine, CachyRyoku reached a root shell and detected NVMe devices and filesystems. Secure Boot blocked that boot path without key enrollment. The test succeeded with Secure Boot temporarily disabled, and the original setting was restored. Other UEFI boot results remain pending in the manifest.

The tested live environment included `btrfs`, `arch-chroot`, `e2fsck`, `resize2fs`, `parted`, `fdisk` and `efibootmgr`. It lacked `rsync` and `smartctl`. Check tool availability before relying on an image for a specific task.

## Safety and contributions

Read the [safety model](docs/design/safety-model.md) before writing to storage. Keep machine inventories, serial numbers, recovery credentials and raw logs private. When contributing a test result, identify the image version, operation, expected outcome, observed result and any untested steps. Replace machine-specific data with synthetic examples.

## License

[GPL-3.0-only](LICENSE) · Copyright © 2026 [aexyss](https://github.com/aexyss). Third-party tools and images retain their own licenses. PHARMAKON is independent of [Ventoy](https://github.com/ventoy/Ventoy), [CachyOS](https://github.com/CachyOS) and [Ryoku](https://github.com/Ryoku-dev/ryoku).
