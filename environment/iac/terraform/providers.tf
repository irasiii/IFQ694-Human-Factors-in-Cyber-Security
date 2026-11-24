# providers.tf — Terraform docker provider (primary stack for this lab).
#
# Works with Terraform 1.5.5 and Docker Desktop on Windows 10 Home via WSL2.
# Run terraform from inside WSL2 Ubuntu; it talks to the Docker Desktop
# daemon on the default socket.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0" # 3.x is compatible with Terraform 1.5.5
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

provider "docker" {
  # On WSL2 with Docker Desktop integration enabled, the default unix
  # socket is exposed inside the distro. Override via TF var if needed.
  host = var.docker_host
}
