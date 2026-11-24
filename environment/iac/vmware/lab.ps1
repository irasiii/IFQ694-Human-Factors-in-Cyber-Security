<#
  lab.ps1 — one-command VMware Workstation Pro lifecycle for the IFQ694 A3 lab.

  Reference machine: VMware Workstation Pro 17.0.0 on Windows 10, with an
  isolated host-only network VMnet2 (192.168.153.0/24, NAT OFF, DHCP off),
  and FRESH VMs built by you under D:\k8s:
      kali   (SET)              -> 192.168.153.10
      ubuntu (GoPhish+MailHog)  -> 192.168.153.20

  This script drives the VM lifecycle with vmrun (full path below, since
  vmrun.exe is not on PATH) and then hands configuration to Ansible running
  in WSL. It does NOT create the VMs or install the OS — build those once in
  the VMware GUI on VMnet2 (see the runbook), then use this to run, verify,
  snapshot and provision them.

  Usage (PowerShell, from environment\iac\vmware):
      .\lab.ps1 up          # start both VMs, wait for SSH, run Ansible in WSL
      .\lab.ps1 status       # list running VMs
      .\lab.ps1 snapshot     # snapshot both as 'clean-lab-ready'
      .\lab.ps1 revert       # revert both to 'clean-lab-ready'
      .\lab.ps1 down         # soft-stop both VMs

  SAFETY: VMnet2 has no NAT — the lab has no internet route. Targets and the
  domain are fictional. Review before running; nothing is run for you.
#>

param(
  [Parameter(Position = 0)]
  [ValidateSet('up', 'down', 'status', 'snapshot', 'revert')]
  [string]$Action = 'status'
)

# ---- configuration (edit these to match your machine) --------------------
$VMRUN      = 'C:\development\software\VMware\VMware Workstation\vmrun.exe'
$KALI_VMX   = 'D:\k8s\kali\kali.vmx'
$UBUNTU_VMX = 'D:\k8s\ubuntu\ubuntu.vmx'
$SNAP_NAME  = 'clean-lab-ready'

# WSL distro that has Ansible installed, and the path to the ansible dir
# as seen from inside WSL (this folder, via /mnt/<drive>/...).
$WSL_DISTRO       = 'Ubuntu-22.04'
$ANSIBLE_DIR_WSL  = '/mnt/c/IFQ694 Human Factors in Cyber Security/Assignments/Assignments-3/github-scaffold/IFQ694-repo/environment/iac/ansible'
# Kali WSL distro for SET (optional convenience):
$KALI_WSL_DISTRO  = 'kali-linux'

$VMS = @($KALI_VMX, $UBUNTU_VMX)

function Invoke-VMrun { param([string[]]$Args) & $VMRUN -T ws @Args }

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

if (-not (Test-Path $VMRUN)) { throw "vmrun not found at $VMRUN — fix the path at the top of this script." }

switch ($Action) {
  'up' {
    foreach ($vmx in $VMS) {
      if (-not (Test-Path $vmx)) { Write-Warning "VMX not found: $vmx (build the VM first)"; continue }
      Write-Host "==> starting $vmx"
      Invoke-VMrun @('start', $vmx, 'gui')
    }
    Wait-ForSsh '192.168.153.20' | Out-Null   # ubuntu (services)
    Wait-ForSsh '192.168.153.10' | Out-Null   # kali (SET)
    Write-Host "==> provisioning MailHog + GoPhish on ubuntu via Ansible (WSL)"
    wsl -d $WSL_DISTRO -- bash -lc "cd '$ANSIBLE_DIR_WSL' && ansible-playbook -i inventory.vmware.ini site.yml --limit services"
    Write-Host "==> provisioning SET on kali via Ansible (WSL)"
    wsl -d $WSL_DISTRO -- bash -lc "cd '$ANSIBLE_DIR_WSL' && ansible-playbook -i inventory.vmware.ini site.yml --limit attacker"
    Write-Host "==> done. MailHog http://192.168.153.20:8025  GoPhish https://192.168.153.20:3333"
  }
  'down'     { foreach ($vmx in $VMS) { Write-Host "==> stopping $vmx"; Invoke-VMrun @('stop', $vmx, 'soft') } }
  'status'   { Write-Host '==> running VMs:'; & $VMRUN list }
  'snapshot' { foreach ($vmx in $VMS) { Write-Host "==> snapshot $vmx -> $SNAP_NAME"; Invoke-VMrun @('snapshot', $vmx, $SNAP_NAME) } }
  'revert'   { foreach ($vmx in $VMS) { Write-Host "==> revert $vmx -> $SNAP_NAME"; Invoke-VMrun @('revertToSnapshot', $vmx, $SNAP_NAME); Invoke-VMrun @('start', $vmx, 'gui') } }
}
