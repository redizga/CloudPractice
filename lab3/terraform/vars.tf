variable "os_auth_url" {
  default = "https://api.selvpc.ru/identity/v3"
}

variable "domain_name" {
  sensitive = true
}

variable "tenant_id" {
  sensitive = true
}

variable "user_name" {
  sensitive = true
}

variable "password" {
  sensitive = true
}

variable "region" {
  default = "ru-7"
}

variable "zone" {
  default = "ru-7a"

  validation {
    condition     = can(regex("ru-7a", var.zone))
    error_message = "Preemptible servers are available in ru-7a zone only."
  }
}

variable "keypair_name" {
  default = "lab3-keypair"
}

variable "keypair_public_key_path" {
  default = "~/.ssh/id_rsa.pub"
}

variable "image_name" {
  default = "Ubuntu 22.04 LTS 64-bit"
}

variable "volume_type" {
  default = "basic.ru-7a"
}

variable "server_vcpus" {
  default = 1
}

variable "server_ram_mb" {
  default = 2048
}

variable "server_disk_gb" {
  default = 10
}
