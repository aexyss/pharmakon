# Windows driver inventory protocol (experimental)

Status: **candidate, not validated on Windows**. Target: installed Windows 10/11,
Windows PowerShell 5.1. Not a WinPE recovery or driver installation tool.

## Objective

Provide an auditable equivalent to a hardware-first inventory workflow on Windows,
without third-party update utilities. Use locally available Windows PnP/CIM providers.

## Run

From the repository root in Windows PowerShell:

```powershell
.\scripts\windows\driver-inventory.ps1 -Bus PCI
.\scripts\windows\driver-inventory.ps1 -Bus USB
.\scripts\windows\driver-inventory.ps1 -ProblemsOnly
.\scripts\windows\driver-inventory.ps1 -Format Json -OutputPath .\drivers-before.json
```

If script execution is blocked, inspect the configured policy and use an approved
execution method; do not weaken machine-wide policy. No administrator elevation
is requested automatically. Output files must not already exist.

## Interpretation

- `no-problem-reported` means no problem was detected by the selected providers;
  it does not certify driver integrity, version currency or compatibility.
- `driver-not-installed` maps to Windows problem code 28.
- `disabled` maps to code 22 and can be intentional.
- `device-problem` means Windows reports a nonzero code or error/degraded status.
- `driver-record-unavailable` and `driver-record-ambiguous` are incomplete discovery,
  not proof that a driver is absent.
- `driver-reported-unsigned` is provider metadata, not independent signature validation.
- `unverified` means available evidence is incomplete.
- `-ProblemsOnly` includes explicit problem/disabled/unsigned states, not unknowns.

Model IDs include PCI vendor/device/subsystem or USB vendor/product where supported.
Full instance IDs, machine name, usernames and serial-number fields are not exported.
Friendly names may still be user-defined: **reports are private by default**. Review
and sanitize before sharing; never commit raw diagnostic output to the public repository.

## Next steps, deliberately not automated

1. Match device and subsystem identifiers to the exact hardware/OEM.
2. Compare installed version against an applicable official vendor release.
3. Read release notes, prerequisites, and rollback guidance.
4. Prefer Windows Update, OEM support, AMD chipset support, or NVIDIA official tools
   as appropriate. Do not infer that an older date implies an outdated driver.
5. Obtain explicit authorization before installing or removing drivers.
6. Re-run inventory and verify device functionality after any authorized changes.

## Validation checklist (not yet executed)

- [ ] Parse script with Windows PowerShell 5.1 AST without errors.
- [ ] Run in a non-elevated account on Windows 11; compare PCI/USB inventory to Device Manager.
- [ ] Compare problem codes with `pnputil /enum-devices /problem`.
- [ ] Confirm `-Bus PCI` returns only PCI; similarly for USB.
- [ ] Parse JSON using `ConvertFrom-Json`; check zero/one/many devices.
- [ ] Confirm an existing output file is never overwritten.
- [ ] Confirm full instance IDs, serial-number fields and host names are not explicitly emitted.
- [ ] Verify no downloads, writes outside the explicit report path, driver operations or elevation.
- [ ] Record sanitized validation evidence before considering this helper operational.

## References

- [Get-PnpDevice](https://learn.microsoft.com/powershell/module/pnpdevice/get-pnpdevice)
- [Win32_PnPEntity](https://learn.microsoft.com/windows/win32/cimwin32prov/win32-pnpentity)
- [Win32_PnPSignedDriver](https://learn.microsoft.com/windows/win32/cimwin32prov/win32-pnpsigneddriver)
- [PnPUtil command syntax](https://learn.microsoft.com/windows-hardware/drivers/devtest/pnputil-command-syntax)
