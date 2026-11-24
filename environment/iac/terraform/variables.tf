# variables.tf

variable "docker_host" {
  description = "Docker daemon socket. Default works for Docker Desktop + WSL2."
  type        = string
  default     = "unix:///var/run/docker.sock"
}

variable "fictional_domain" {
  description = "The fictional organisation's email domain (never a real one)."
  type        = string
  default     = "technosinc-fiction.lab"
}

variable "mailhog_version" {
  type    = string
  default = "v1.0.1"
}

variable "gophish_version" {
  type    = string
  default = "0.12.1" # Docker Hub tag (no 'v' prefix — 'v0.12.1' does not exist)
}

variable "gophish_admin_password" {
  description = "Initial GoPhish admin password (lab only; not a real secret)."
  type        = string
  default     = "changeMe_lab_only"
  sensitive   = true
}

# Host ports published to 127.0.0.1 in WSL so you can browse/screenshot.
variable "ports" {
  type = object({
    mailhog_smtp  = number
    mailhog_ui    = number
    gophish_admin = number
    gophish_phish = number
  })
  default = {
    mailhog_smtp  = 1025
    mailhog_ui    = 8025
    gophish_admin = 3333
    gophish_phish = 8080 # 8080 on host so it never clashes with SET :80 in Kali WSL
  }
}
