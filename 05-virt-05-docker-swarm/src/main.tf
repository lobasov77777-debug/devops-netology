terraform {
  required_version = ">= 1.5"
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "0.129.0"
    }
  }
}
variable "folder" { type = string }
variable "client_ip" { type = string }
variable "public_key" { type = string }
variable "phase" {
  type = string
  validation {
    condition     = contains(["app", "monitor"], var.phase)
    error_message = "Use app or monitor."
  }
}
provider "yandex" {
  folder_id = var.folder
  zone      = "ru-central1-d"
}
locals {
  prefix = "netology-swarm-${var.phase}"
  nodes  = ["manager", "worker1", "worker2"]
  inventory = { for role, node in yandex_compute_instance.node : role => {
    ansible_host = node.network_interface[0].ip_address
    public_ip    = node.network_interface[0].nat_ip_address
  } }
}
data "yandex_compute_image" "ubuntu" { family = "ubuntu-2204-lts" }
variable "network_id" { type = string }
resource "yandex_vpc_subnet" "lab" {
  name           = local.prefix
  zone           = "ru-central1-d"
  network_id     = var.network_id
  v4_cidr_blocks = ["10.73.5.0/24"]
}
resource "yandex_vpc_security_group" "lab" {
  name       = local.prefix
  network_id = var.network_id
  ingress {
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["${var.client_ip}/32"]
  }
  ingress {
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["10.73.5.0/24"]
  }
  egress {
    protocol       = "ANY"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "yandex_compute_instance" "node" {
  for_each    = toset(local.nodes)
  name        = "${local.prefix}-${each.key}"
  hostname    = each.key
  platform_id = "standard-v3"
  resources {
    cores         = 2
    core_fraction = 20
    memory        = 2
  }
  scheduling_policy { preemptible = true }
  boot_disk {
    auto_delete = true
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-hdd"
      size     = 10
    }
  }
  network_interface {
    subnet_id          = yandex_vpc_subnet.lab.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.lab.id]
  }
  metadata = {
    user-data = "#cloud-config\n${yamlencode({ users = [{ name = "ubuntu", sudo = "ALL=(ALL) NOPASSWD:ALL", shell = "/bin/bash", ssh_authorized_keys = [trimspace(file(var.public_key))] }] })}"
  }
}
output "nodes" { value = local.inventory }
resource "terraform_data" "configure" {
  triggers_replace = [for n in yandex_compute_instance.node : n.id]
  provisioner "local-exec" {
    interpreter = ["pwsh.exe", "-NoProfile", "-File"]
    command     = "configure.ps1"
    environment = {
      NODES = jsonencode(local.inventory)
      PHASE = var.phase
    }
  }
}
