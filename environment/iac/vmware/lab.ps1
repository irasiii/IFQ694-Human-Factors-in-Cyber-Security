<#
  lab.ps1 - VMware Workstation Pro lifecycle for the IFQ694 A3 lab.

  Reference machine: VMware Workstation Pro 17.0.0, vmrun.exe at the full path
  below (not on PATH), isolated host-only network VMnet2 (192.168.153.0/24,
  NAT off), and two full clones under D:\k8s:

      kali    (SET attacker)              -> 192.168.153.10
      ubuntu  (GoPhish + MailHog/victim)  -> 192.168.153.20

  Each VM keeps its VMX, VMDKs and runtime files in its own folder:
      D:\k8s\kali\kali.vmx
      D:\k8s\ubuntu\ubuntu.vmx

  Usage (PowerShell, from environment\iac\vmware):
      .\lab.ps1 clone     # full-clone the two source VMs into D:\k8s
      .\lab.ps1 prepare   # set one VMnet2 NIC per clone; strip inherited shares
      .\lab.ps1 up        # prepare, start both VMs, wait for SSH, run Ansible in WSL
      .\lab.ps1 status
      .\lab.ps1 snapshot  # snapshot both as 'clean-lab-ready'
      .\lab.ps1 revert
      .\lab.ps1 down

  SAFETY: VMnet2 has no NAT. Targets and the domain are fictional. The source
  VMs are never modified; clone/prepare only writes into D:\k8s.
#>

param(
  [Parameter(Position = 0)]
  [ValidateSet('clone', 'prepare', 'up', 'down', 'status', 'snapshot', 'revert')]
  [string]$Action = 'status'
)

# ---- configuration (edit these to match your machine) --------------------
$VMRUN            = 'C:\development\software\VMware\VMware Workstation\vmrun.exe'
$VMROOT           = 'D:\k8s'
$SOURCE_KALI_VMX  = 'C:\Kali-zSecurity\Kali 2024 x64 Customized by zSecurity v1.0.15.vmx'
$SOURCE_UBUNTU_VMX = 'F:\QUT\vm\ubuntu-20\Ubuntu 64-bit.vmx'
$KALI_VMX         = Join-Path $VMROOT 'kali\kali.vmx'
$UBUNTU_VMX       = Join-Path $VMROOT 'ubuntu\ubuntu.vmx'
$MACS             = @{
  $KALI_VMX   = '00:50:56:2A:00:0A'
  $UBUNTU_VMX = '00:50:56:2A:00:14'
}
$NAMES            = @{ $KALI_VMX = 'kali'; $UBUNTU_VMX = 'ubuntu' }
$IP_ADDRESSES     = @{ $KALI_VMX = '192.168.153.10'; $UBUNTU_VMX = '192.168.153.20' }
$SNAP_NAME        = 'clean-lab-ready'

# WSL distro that has Ansible installed, and the ansible dir as WSL sees it.
$WSL_DISTRO      = 'Ubuntu-22.04'
$ANSIBLE_DIR_WSL = '/mnt/c/IFQ694 Human Factors in Cyber Security/Assignments/Assignments-3/environment/iac/ansible'

$VMS = @($KALI_VMX, $UBUNTU_VMX)

function Invoke-VMrun {
  param([string[]]$VmArgs)
  & $VMRUN -T ws @VmArgs
  if ($LASTEXITCODE -ne 0) { throw "vmrun failed ($LASTEXITCODE): $($VmArgs -join ' ')" }
}

function Assert-VMX {
  param([string]$Path)
  if (-not (Test-Path -LiteralPath $Path)) { throw "VMX not found: $Path" }
}

function Copy-FullVm {
  param([string]$Source, [string]$Destination, [string]$Name)
  Assert-VMX $Source
  if (Test-Path -LiteralPath $Destination) { Write-Warning "Destination already exists: $Destination"; return }
  $destDir = Split-Path -Parent $Destination
  New-Item -ItemType Directory -Path $destDir -Force | Out-Null
  Write-Host "==> full clone $Name"
  Write-Host "    from $Source"
  Write-Host "    into $Destination"
  Invoke-VMrun @('clone', $Source, $Destination, 'full', "-cloneName=$Name")
}

function Set-SingleVmnet2Nic {
  param([string]$Vmx, [string]$Name, [string]$Mac)

  $lines = Get-Content -LiteralPath $Vmx
  $clean = $lines | Where-Object {
    $_ -notmatch '^ethernet[0-9]+\.' -and
    $_ -notmatch '^sharedFolder' -and
    $_ -notmatch '^checkpoint\.vmState' -and
    $_ -notmatch '^powerType\.suspend' -and
    $_ -notmatch '^mks\.enable3d' -and
    $_ -notmatch '^svga\.graphicsMemoryKB' -and
    $_ -notmatch '^vmotion\.svga\.supports3D'
  }
  if ($clean -match '^displayName\s*=') {
    $clean = $clean -replace '^displayName\s*=.*', ('displayName = "' + $Name + '"')
  } else {
    $clean += 'displayName = "' + $Name + '"'
  }
  $clean += @(
    'ethernet0.present = "TRUE"',
    'ethernet0.startConnected = "TRUE"',
    'ethernet0.allowGuestConnectionControl = "FALSE"',
    'ethernet0.connectionType = "custom"',
    'ethernet0.vnet = "VMnet2"',
    'ethernet0.virtualDev = "e1000"',
    'ethernet0.addressType = "static"',
    ('ethernet0.address = "' + $Mac + '"'),
    'ethernet0.pciSlotNumber = "33"',
    'ethernet0.generatedAddressOffset = "0"',
    'sharedFolder.maxNum = "0"',
    'mks.enable3d = "FALSE"',
    'svga.graphicsMemoryKB = "262144"'
  )
  Set-Content -LiteralPath $Vmx -Value $clean -Encoding ascii
}

function Prepare-Vm {
  param([string]$Vmx)
  Assert-VMX $Vmx
  $dir = Split-Path -Parent $Vmx
  Write-Host "==> prepare $Vmx for VMnet2 only"
  Set-SingleVmnet2Nic -Vmx $Vmx -Name $NAMES[$Vmx] -Mac $MACS[$Vmx]
  Get-ChildItem -LiteralPath $dir -Directory -Filter '*.lck' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
  Get-ChildItem -LiteralPath $dir -File -Filter '*.vmem' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
  Get-ChildItem -LiteralPath $dir -File -Filter '*.nvram' -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}

function Wait-ForSsh {
  param([string]$IpAddr, [int]$TimeoutSec = 180)
  Write-Host "   waiting for SSH on $IpAddr ..."
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    $ok = Test-NetConnection -ComputerName $IpAddr -Port 22 -WarningAction SilentlyContinue
    if ($ok.TcpTestSucceeded) { Write-Host "   SSH up on $IpAddr"; return $true }
    Start-Sleep -Seconds 5
  }
  Write-Warning "   SSH not reachable on $IpAddr within $TimeoutSec s"
  return $false
}

if (-not (Test-Path -LiteralPath $VMRUN)) { throw "vmrun not found at $VMRUN - fix the path at the top of this script." }

switch ($Action) {
  'clone' {
    Copy-FullVm -Source $SOURCE_KALI_VMX -Destination $KALI_VMX -Name 'kali'
    Copy-FullVm -Source $SOURCE_UBUNTU_VMX -Destination $UBUNTU_VMX -Name 'ubuntu'
    Write-Host '==> clones created. Next: .\lab.ps1 prepare'
  }
  'prepare' {
    foreach ($vmx in $VMS) { Prepare-Vm -Vmx $vmx }
    Write-Host '==> both clones now have a single VMnet2 NIC and no inherited shared folders.'
  }
  'up' {
    foreach ($vmx in $VMS) {
      Prepare-Vm -Vmx $vmx
      Write-Host "==> starting $vmx"
      Invoke-VMrun @('start', $vmx, 'gui')
    }
    Wait-ForSsh $IP_ADDRESSES[$UBUNTU_VMX] | Out-Null
    Wait-ForSsh $IP_ADDRESSES[$KALI_VMX] | Out-Null
    Write-Host '==> provisioning MailHog + GoPhish on ubuntu via Ansible (WSL)'
    wsl -d $WSL_DISTRO -- bash -lc "cd '$ANSIBLE_DIR_WSL'; ansible-playbook -i inventory.vmware.ini site.yml --limit services"
    Write-Host '==> provisioning SET on kali via Ansible (WSL)'
    wsl -d $WSL_DISTRO -- bash -lc "cd '$ANSIBLE_DIR_WSL'; ansible-playbook -i inventory.vmware.ini site.yml --limit attacker"
    Write-Host '==> done. MailHog http://192.168.153.20:8025  GoPhish https://192.168.153.20:3333'
  }
  'down' {
    foreach ($vmx in $VMS) { Write-Host "==> stopping $vmx"; Invoke-VMrun @('stop', $vmx, 'soft') }
  }
  'status' {
    Write-Host '==> running VMs:'
    & $VMRUN list
  }
  'snapshot' {
    foreach ($vmx in $VMS) { Write-Host "==> snapshot $vmx -> $SNAP_NAME"; Invoke-VMrun @('snapshot', $vmx, $SNAP_NAME) }
  }
  'revert' {
    foreach ($vmx in $VMS) {
      Write-Host "==> revert $vmx -> $SNAP_NAME"
      Invoke-VMrun @('revertToSnapshot', $vmx, $SNAP_NAME)
      Invoke-VMrun @('start', $vmx, 'gui')
    }
  }
}
