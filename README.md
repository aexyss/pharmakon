# PHARMAKON

**Portable System Recovery & Diagnostics Toolkit**

> The difference between remedy and poison lies in its administration.

![Status](https://img.shields.io/badge/status-early_development-orange)
![Version](https://img.shields.io/badge/version-0.1.0-blue)
![Platform](https://img.shields.io/badge/platform-x86__64-lightgrey)
![Boot](https://img.shields.io/badge/boot-Ventoy-purple)

## Overview

PHARMAKON is a portable, reproducible and security-aware system recovery toolkit built around Ventoy.

Its purpose is to provide a structured environment for operating system recovery, hardware diagnostics, storage management, system deployment and technical experimentation.

Rather than accumulating bootable images, PHARMAKON aims to establish a maintainable collection of validated tools, documented procedures and reproducible recovery workflows.

## Project status

**v0.1.0 — Genesis**

PHARMAKON is currently in early development. Its initial architecture and boot infrastructure have been validated on physical hardware.

Recovery procedures, automated deployment and broader hardware compatibility remain under development.

## Objectives

- Recover unbootable operating systems.
- Diagnose hardware and software failures.
- Manage storage devices and filesystems.
- Deploy Linux and Windows environments.
- Create and restore system backups.
- Evaluate hardware and driver compatibility.
- Support reproducible quality assurance.
- Maintain offline technical documentation.

## Architecture

The project separates its source repository from the physical recovery medium.

- **Repository:** configuration, documentation, scripts and validation procedures.
- **Physical medium:** bootable images, recovery utilities and locally deployed resources.

Multiple physical instances of PHARMAKON may be maintained independently.

### Recovery medium structure

```text
PHARMAKON/
├── boot/
│   ├── backup/
│   ├── diagnostics/
│   ├── linux/
│   ├── rescue/
│   └── windows/
├── documentation/
│   ├── cheatsheets/
│   ├── machines/
│   └── protocols/
├── drivers/
├── logs/
├── scripts/
├── toolkit/
│   ├── linux/
│   └── windows/
├── transfer/
├── ventoy/
└── README.md
```

## Storage and recovery protocols

The [protocol index](docs/protocols/protocol-index.md) links to manual procedures in Spanish, anonymized test observations and proposed helper designs. Each entry describes its validation scope.

## Getting started

The initial deployment process is manual.

### Requirements

- A compatible USB storage device.
- A supported Ventoy installation.
- Bootable images obtained from trusted sources.
- Authorization to access and maintain the target computer.

### Deployment

1. Identify and verify the target storage device.
2. Install Ventoy following its official documentation.
3. Create the PHARMAKON directory structure.
4. Obtain the required recovery images and utilities.
5. Verify their integrity and authenticity.
6. Test boot compatibility on the intended hardware.
7. Document the results and known limitations.

**Warning:** Installing Ventoy may erase existing data on the selected device. Always verify the target device and preserve important data before proceeding.

## Initial validation

The first prototype was tested on an x86-64 desktop system using UEFI firmware and a CachyOS-based Ryoku installation image.

| Test | Result |
|---|---|
| UEFI device detection | PASS |
| Ventoy initialization | PASS |
| ISO copy integrity | PASS |
| CachyRyoku boot | PASS |
| Virtual console access | PASS |
| Root shell access | PASS |
| Internal NVMe detection | PASS |
| Filesystem recognition | PASS |
| Boot with Secure Boot enabled and no Ventoy key enrolled | BLOCKED |
| Boot with Secure Boot temporarily disabled | PASS |
| Secure Boot restoration | PASS |
| Return to installed operating system | PASS |

### Recovery environment capabilities

The initial CachyRyoku recovery environment provides a root shell through a secondary virtual console.

The following utilities were detected:

- `mount`
- `chroot`
- `arch-chroot`
- `btrfs`
- `resize2fs`
- `e2fsck`
- `parted`
- `fdisk`
- `efibootmgr`

The following utilities were not present:

- `smartctl`
- `rsync`

Tool availability has been verified. Individual recovery operations have not yet been validated.

## Security model

PHARMAKON prioritizes informed and reversible interventions over convenience.

### Operational principles

1. Diagnose before intervening.
2. Verify before executing.
3. Preserve data before modifying storage.
4. Prefer reversible operations.
5. Minimize changes to existing security configurations.
6. Document interventions and their outcomes.
7. Never confuse tool availability with operational competence.

### Secure Boot

Ventoy may require additional trust enrollment or changes to firmware security settings.

The reference deployment avoids persistent enrollment of Ventoy certificates. When necessary, Secure Boot may be temporarily disabled with authorization and restored after maintenance.

Before modifying firmware security settings, verify the availability of recovery credentials for encrypted systems, including BitLocker.

PHARMAKON does not claim universal Secure Boot compatibility.

### Data privacy

The public repository must not contain:

- Credentials or private keys.
- Personal recovery data.
- Sensitive system logs.
- Proprietary operating system images.
- Private machine configurations or identifiers.

## Tool validation

Every recovery tool should be evaluated before being considered operational.

- [ ] Obtained from a trusted source.
- [ ] Authenticity verified.
- [ ] File integrity verified.
- [ ] Boot compatibility tested, where applicable.
- [ ] Functionality validated.
- [ ] Limitations documented.

Validation results should distinguish between successful detection, successful execution and successful recovery.

## Roadmap

- [x] Initial directory architecture.
- [x] Ventoy-based reference deployment.
- [x] Physical boot validation.
- [x] Initial recovery environment inventory.
- [x] Secure Boot behavior assessment.
- [ ] Recovery protocol documentation.
- [ ] Tool catalog and version manifests.
- [ ] Deployment automation.
- [ ] Automated integrity verification.
- [ ] Hardware compatibility matrix.
- [ ] Non-destructive recovery testing.
- [ ] Backup and restoration testing.
- [ ] Stable release.

## Upstream projects

PHARMAKON builds upon existing open-source technologies.

- [Ventoy](https://github.com/ventoy/Ventoy)
- [CachyOS](https://cachyos.org/)
- [Ryoku](https://github.com/Ryoku-dev/ryoku)

PHARMAKON is an independent project and is not officially affiliated with these projects.
```markdown
## License

PHARMAKON is licensed under the GNU General Public License v3.0 only (GPL-3.0-only).

Copyright (c) 2026 aexyss.

Third-party tools and resources remain subject to their respective licenses.

See [LICENSE](LICENSE) for details.
```
## Maintainer

[aexyss](https://github.com/aexyss)

---

*Pharmakon — φάρμακον.*

*Remedy and poison. The instrument remains the same; its administration determines the outcome.*
