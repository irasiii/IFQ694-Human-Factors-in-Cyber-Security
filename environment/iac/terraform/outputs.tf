# outputs.tf — where to point your browser once `terraform apply` finishes.

output "mailhog_web_inbox" {
  value       = "http://127.0.0.1:${var.ports.mailhog_ui}"
  description = "MailHog captured-mail dashboard (screenshot this)."
}

output "mailhog_smtp" {
  value       = "127.0.0.1:${var.ports.mailhog_smtp} (in-net: 172.30.0.20:1025)"
  description = "SMTP endpoint GoPhish relays through."
}

output "gophish_admin_ui" {
  value       = "https://127.0.0.1:${var.ports.gophish_admin}"
  description = "GoPhish admin UI (accept the self-signed cert; change the password)."
}

output "gophish_phish_server" {
  value       = "http://127.0.0.1:${var.ports.gophish_phish}"
  description = "GoPhish landing-page server (host 8080 -> container 80)."
}

output "labnet" {
  value       = "${docker_network.labnet.name} (internal=true, 172.30.0.0/24, no internet)"
  description = "The isolated Docker network. MailHog cannot deliver outward."
}

output "sending_profile_host" {
  value       = "172.30.0.20:1025"
  description = "Use this as the GoPhish Sending Profile host (MailHog, same network)."
}
