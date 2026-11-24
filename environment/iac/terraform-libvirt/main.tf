# main.tf — ALTERNATIVE: full VMs via Terraform + libvirt/KVM (Linux hosts).
#
# Use this instead of the Docker-primary stack when you are on a Linux host
# with KVM (not Windows 10 Home, which has no Hyper-V and runs Docker
# Desktop instead). It builds real VMs on an isolated libvirt network, then
# you run the SAME Ansible site.yml to install MailHog/GoPhish/SET.
#
# Prereqs: libvirt + qemu-kvm, the dmacvicar/libvirt provider, a base
# cloud image. Review before running; isolated network only.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "~> 0.7"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

variable "image_url" {
  description = "Base cloud image (download once, host it locally for isolation)."
  type        = string
  default     = "https://cloud-images.ubuntu.com/jammy/current/jammy-server-cloudimg-amd64.img"
}

# ---- isolated network (no NAT forwarding) --------------------------------
resource "libvirt_network" "labnet" {
  name      = "ifq694-labnet"
  mode      = "none" # isolated: no forwarding to the host's uplink
  domain    = "technosinc-fiction.lab"
  addresses = ["192.168.56.0/24"]
  dhcp { enabled = false }
}

resource "libvirt_volume" "base" {
  name   = "ifq694-base.qcow2"
  source = var.image_url
  format = "qcow2"
}

locals {
  nodes = {
    services = "192.168.56.20"
    target1  = "192.168.56.30"
    # kali is usually built from the Kali image separately
  }
}

resource "libvirt_volume" "disk" {
  for_each       = local.nodes
  name           = "ifq694-${each.key}.qcow2"
  base_volume_id = libvirt_volume.base.id
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "ci" {
  for_each  = local.nodes
  name      = "ifq694-${each.key}-ci.iso"
  user_data = <<-EOT
    #cloud-config
    hostname: ${each.key}
    users:
      - name: ubuntu
        sudo: ALL=(ALL) NOPASSWD:ALL
        ssh_authorized_keys:
          - ${trimspace(file("~/.ssh/id_rsa.pub"))}
    write_files:
      - path: /etc/netplan/60-lab.yaml
        content: |
          network:
            version: 2
            ethernets:
              enp1s0:
                dhcp4: no
                addresses: [${each.value}/24]
    runcmd:
      - netplan apply
  EOT
}

resource "libvirt_domain" "vm" {
  for_each = local.nodes
  name     = "ifq694-${each.key}"
  memory   = 2048
  vcpu     = 2

  cloudinit = libvirt_cloudinit_disk.ci[each.key].id

  network_interface {
    network_id = libvirt_network.labnet.id
    addresses  = [each.value]
  }

  disk { volume_id = libvirt_volume.disk[each.key].id }

  console {
    type        = "pty"
    target_type = "serial"
    target_port = "0"
  }
}

output "next_step" {
  value = "VMs up on 192.168.56.0/24. Now: cd ../ansible && ansible-playbook -i inventory.ini site.yml"
}
