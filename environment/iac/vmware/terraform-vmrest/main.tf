# main.tf — ADVANCED alternative: Terraform-managed VMware Workstation VMs
# via the Workstation REST API (vmrest). Use only if you want Terraform to
# own the VM lifecycle instead of the vmrun scripts (lab.ps1 / lab.sh).
#
# Requires:
#   * VMware Workstation Pro 17 (you have 17.0.0).
#   * The REST API daemon running:
#       "C:\development\software\VMware\VMware Workstation\vmrest.exe" -C   # set credentials once
#       "C:\development\software\VMware\VMware Workstation\vmrest.exe"      # then run it (http://127.0.0.1:8697)
#   * A community provider (no official HashiCorp one for Workstation), e.g.
#     elsudano/vmworkstation. Terraform can only CLONE an existing template
#     VM over vmrest — it cannot install an OS — so you still build a base
#     VM once in the GUI on VMnet2.
#
# For this assignment the vmrun scripts are simpler and fully sufficient;
# this file is here to show the declarative option.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    vmworkstation = {
      source  = "elsudano/vmworkstation"
      version = "~> 1.1"
    }
  }
}

provider "vmworkstation" {
  user     = var.vmrest_user
  password = var.vmrest_password
  url      = "http://127.0.0.1:8697/api"
  https    = false
  debug    = true
}

variable "vmrest_user" { type = string }
variable "vmrest_password" {
  type      = string
  sensitive = true
}

# ID of a base VM you already created on VMnet2 (clone source).
variable "base_vm_id" { type = string }

resource "vmworkstation_vm" "ubuntu" {
  sourceid     = var.base_vm_id
  denomination = "ifq694-ubuntu"
  description  = "GoPhish + MailHog on VMnet2 (isolated)"
  processors   = 2
  memory       = 2048
}

resource "vmworkstation_vm" "kali" {
  sourceid     = var.base_vm_id
  denomination = "ifq694-kali"
  description  = "SET on VMnet2 (isolated)"
  processors   = 2
  memory       = 4096
}

# NOTE: attach both NICs to VMnet2 (custom, host-only, NAT off) in the GUI
# or via the REST API after clone, then provision with the SAME Ansible:
#   ansible-playbook -i ../../ansible/inventory.vmware.ini ../../ansible/site.yml
