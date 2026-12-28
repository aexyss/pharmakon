#requires -Version 5.1
<#
.SYNOPSIS
    Read-only inventory of present Windows Plug and Play devices and drivers.
.DESCRIPTION
    No network, elevation, installation, downloads or system changes.
    JSON contains model identifiers, never full PnP instance IDs.
    Friendly names can still contain user-specific information; review before sharing.
.EXAMPLE
    .\driver-inventory.ps1 -Bus PCI
.EXAMPLE
    .\driver-inventory.ps1 -ProblemsOnly
.EXAMPLE
    .\driver-inventory.ps1 -Format Json -OutputPath .\drivers.json
#>
[CmdletBinding()]
param(
    [ValidateSet('All','PCI','USB','ACPI','HDAUDIO','DISPLAY','HID','SWD','ROOT')]
    [string] $Bus = 'All',
    [switch] $ProblemsOnly,
    [ValidateSet('Table','Json')]
    [string] $Format = 'Table',
    [string] $OutputPath
)

$ErrorActionPreference = 'Stop'

function Get-ModelId {
    param([string] $InstanceId)
    # Allowlist vendor/product fields; never include the instance-specific suffix.
    if ($InstanceId -match '^(PCI)\\VEN_([0-9A-F]{4})&DEV_([0-9A-F]{4})(?:&SUBSYS_([0-9A-F]{8}))?') {
        $id = 'PCI\VEN_{0}&DEV_{1}' -f $Matches[2], $Matches[3]
        if ($Matches[4]) { $id += '&SUBSYS_' + $Matches[4] }
        return $id.ToUpperInvariant()
    }
    if ($InstanceId -match '^USB\\VID_([0-9A-F]{4})&PID_([0-9A-F]{4})') {
        return ('USB\VID_{0}&PID_{1}' -f $Matches[1], $Matches[2]).ToUpperInvariant()
    }
    return $null
}

function Get-Assessment {
    param($Code, [string] $Status, $Driver)
    if ($Code -eq 28) { return 'driver-not-installed' }
    if ($Code -eq 22) { return 'disabled' }
    if ($null -ne $Code -and $Code -ne 0) { return 'device-problem' }
    if ($Status -eq 'Error' -or $Status -eq 'Degraded') { return 'device-problem' }
    if ($null -eq $Driver) { return 'driver-record-unavailable' }
    if ($Driver.IsSigned -eq $false) { return 'driver-reported-unsigned' }
    if ($null -eq $Code -or $Status -eq 'Unknown' -or $null -eq $Driver.IsSigned) { return 'unverified' }
    return 'no-problem-reported'
}

if (-not (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue)) {
    throw 'Get-PnpDevice is unavailable. Run on installed Windows 10/11 using Windows PowerShell 5.1.'
}

# All reads are local. Instance IDs are used only as in-memory join keys.
$present = @(Get-PnpDevice -PresentOnly)
$entities = @{}
foreach ($item in Get-CimInstance -ClassName Win32_PnPEntity) {
    if ($item.DeviceID) { $entities[$item.DeviceID] = $item }
}
$drivers = @{}
foreach ($item in Get-CimInstance -ClassName Win32_PnPSignedDriver) {
    if ($item.DeviceID) {
        if (-not $drivers.ContainsKey($item.DeviceID)) { $drivers[$item.DeviceID] = @() }
        $drivers[$item.DeviceID] += $item
    }
}

$rows = @(
    foreach ($device in $present) {
        $key = [string] $device.InstanceId
        if (-not $key) { continue }
        $busName = ($key -split '\\', 2)[0].ToUpperInvariant()
        if ($Bus -ne 'All' -and $busName -ne $Bus) { continue }
        $entity = $entities[$key]
        $candidates = @($drivers[$key] | Where-Object { $null -ne $_ })
        # Do not pick a random record if the provider returns ambiguous matches.
        $driver = $null
        if ($candidates.Count -eq 1) { $driver = $candidates[0] }
        $code = $null
        if ($entity -and $null -ne $entity.ConfigManagerErrorCode) {
            $code = [int] $entity.ConfigManagerErrorCode
        }
        $assessment = Get-Assessment -Code $code -Status $device.Status -Driver $driver
        if ($candidates.Count -gt 1 -and $assessment -eq 'driver-record-unavailable') {
            $assessment = 'driver-record-ambiguous'
        }
        if ($ProblemsOnly -and $assessment -notin @('driver-not-installed','disabled','device-problem','driver-reported-unsigned')) { continue }
        $date = $null
        if ($driver -and $driver.DriverDate) { $date = ([datetime] $driver.DriverDate).ToString('yyyy-MM-dd') }
        [pscustomobject][ordered]@{
            Bus = $busName
            ModelId = Get-ModelId $key
            Class = $device.Class
            Name = $device.FriendlyName
            Status = $device.Status
            ProblemCode = $code
            Assessment = $assessment
            Provider = if ($driver) { $driver.DriverProviderName } else { $null }
            Version = if ($driver) { $driver.DriverVersion } else { $null }
            DriverDate = $date
            InfName = if ($driver) { $driver.InfName } else { $null }
            ReportedSigned = if ($driver) { $driver.IsSigned } else { $null }
            DriverRecordCount = $candidates.Count
        }
    }
)
$rows = @($rows | Sort-Object Bus, Class, Name)
$report = [ordered]@{
    SchemaVersion = 1
    CollectedUtc = [datetime]::UtcNow.ToString('o')
    Bus = $Bus
    ProblemsOnly = [bool] $ProblemsOnly
    DeviceCount = $rows.Count
    Devices = $rows
}

if ($OutputPath -or $Format -eq 'Json') {
    $json = $report | ConvertTo-Json -Depth 5
    if ($OutputPath) {
        # CreateNew is atomic with respect to an existing destination.
        $fullPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
        $stream = [System.IO.File]::Open($fullPath, [System.IO.FileMode]::CreateNew)
        try {
            $writer = [System.IO.StreamWriter]::new($stream, [System.Text.UTF8Encoding]::new($false))
            try { $writer.WriteLine($json) } finally { $writer.Dispose() }
        } finally { $stream.Dispose() }
    } else {
        $json
    }
} else {
    $rows | Format-Table Bus, Class, Name, Version, ProblemCode, Assessment -AutoSize
}
