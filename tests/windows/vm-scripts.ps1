# Runs virtualbox/scripts/vm.ps1 and workstation/scripts/vm.ps1 with fake
# VBoxManage and vmrun, in Windows PowerShell as OpenTofu starts them.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File tests\windows\vm-scripts.ps1
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$work = Join-Path ([System.IO.Path]::GetTempPath()) ([System.IO.Path]::GetRandomFileName())
New-Item -ItemType Directory -Path $work | Out-Null
$env:FAKE = $work

[System.IO.File]::WriteAllText("$work\VBoxManage.cmd", @'
@echo off
echo %*>>"%FAKE%\calls.log"
if "%1"=="%FAIL_ON%" goto failed
if "%1"=="showvminfo" goto info
if "%1"=="import" echo x>"%FAKE%\registered"
if "%1"=="unregistervm" del "%FAKE%\registered"
exit /b 0
:info
if not exist "%FAKE%\registered" goto failed
type "%FAKE%\info.txt"
exit /b 0
:failed
echo VBoxManage: error: %1 failed 1>&2
exit /b 1
'@.Replace("`r", '').Replace("`n", "`r`n"))
$escaped = $work.Replace('\', '\\')
[System.IO.File]::WriteAllLines("$work\info.txt", [string[]]@(
    "CfgFile=`"$escaped\\vm\\vm.vbox`"", 'VMState="poweroff"', "`"SCSI-0-0`"=`"$escaped\\vm\\disk.vdi`""))

[System.IO.File]::WriteAllText("$work\vmrun.cmd", @'
@echo off
echo %*>>"%FAKE%\calls.log"
if "%3"=="%FAIL_ON%" goto failed
if "%3"=="clone" copy /y %4 %5 >nul
if "%3"=="deleteVM" del %4
exit /b 0
:failed
echo Error: %3 failed 1>&2
exit /b 1
'@.Replace("`r", '').Replace("`n", "`r`n"))

function Invoke-Script {
    param([string]$Platform, [string]$Action, [string]$FailOn = 'nothing')
    $env:FAIL_ON = $FailOn
    $info = @{
        FilePath               = 'powershell.exe'
        ArgumentList           = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$repo\$Platform\scripts\vm.ps1`"", $Action)
        RedirectStandardOutput = "$work\out.txt"
        RedirectStandardError  = "$work\err.txt"
        NoNewWindow            = $true
        Wait                   = $true
        PassThru               = $true
    }
    return (Start-Process @info).ExitCode
}

function Assert {
    param([bool]$Condition, [string]$Message)
    if ($Condition) { return }
    Get-Content "$work\calls.log", "$work\out.txt", "$work\err.txt" -ErrorAction SilentlyContinue | Write-Host
    throw "FAIL: $Message"
}

$env:VM_NAME = 'vm'; $env:CPU = '2'; $env:MEMORY_MB = '2048'; $env:DISK_GB = '20'
$env:USERDATA_B64 = 'eA=='; $env:METADATA_B64 = 'eA=='; $env:NETWORK_CONFIG_B64 = 'eA=='

Write-Host '== VirtualBox: create and destroy'
$env:VBOXMANAGE = "$work\VBoxManage.cmd"; $env:WORK_DIR = "$work\vms"; $env:OVA = "$work\image.ova"
$env:NETWORK_TYPE = 'bridged'; $env:NETWORK_NAME = 'eth0'
Assert ((Invoke-Script virtualbox create) -eq 0) 'create'
Assert ((Get-Item "$work\vms\vm\seed.iso").Length -gt 0) 'no cloud-init seed'
Assert ((Invoke-Script virtualbox create) -ne 0) 'created a VM twice'
Assert (Test-Path "$work\registered") 'the existing VM was deleted by a second create'
Assert ((Invoke-Script virtualbox destroy) -eq 0) 'destroy'
Assert (-not (Test-Path "$work\registered") -and -not (Test-Path "$work\vms\vm")) 'destroy left files'
Assert ((Invoke-Script virtualbox destroy) -eq 0) 'destroy of a VM that is gone'

Write-Host '== VirtualBox: a failed create leaves nothing behind'
foreach ($step in 'import', 'modifyvm', 'startvm') {
    Assert ((Invoke-Script virtualbox create $step) -ne 0) "${step}: create succeeded"
    Assert (-not (Test-Path "$work\registered") -and -not (Test-Path "$work\vms\vm")) "${step}: the unfinished VM is left"
}
Assert ((Invoke-Script virtualbox create) -eq 0) 'create after a failed one'

Write-Host '== VirtualBox: a local image with a wrong checksum is refused and kept'
Set-Content "$work\image.ova" 'local'
$env:OVA_SOURCE = "$work\image.ova"; $env:OVA_SHA256 = '00'
Assert ((Invoke-Script virtualbox image) -ne 0) 'wrong checksum accepted'
$env:OVA_SHA256 = (Get-FileHash -Algorithm SHA256 "$work\image.ova").Hash
Assert ((Invoke-Script virtualbox image) -eq 0) 'right checksum refused'

Write-Host '== Workstation: a failed create leaves nothing behind'
$env:VMRUN = "$work\vmrun.cmd"; $env:VDISKMANAGER = "$work\vmrun.cmd"
$env:TEMPLATE_VMX = "$work\template.vmx"; $env:VM_VMX = "$work\ws\vm\vm.vmx"
Set-Content "$work\template.vmx" 'displayName = "ubuntu"'
Assert ((Invoke-Script workstation create start) -ne 0) 'create succeeded without a started VM'
Assert (-not (Test-Path "$work\ws\vm")) 'the unfinished VM is left'
Assert ((Invoke-Script workstation create) -eq 0) 'create after a failed one'
Assert ((Invoke-Script workstation create) -ne 0) 'created a VM twice'
Assert (Test-Path $env:VM_VMX) 'the existing VM was deleted by a second create'
Assert ((Invoke-Script workstation destroy) -eq 0) 'destroy'
Assert (-not (Test-Path "$work\ws\vm")) 'destroy left files'

Remove-Item -Recurse -Force $work
Write-Host 'OK'
