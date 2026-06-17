resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

# SSH keypair
resource "openstack_compute_keypair_v2" "lab3_key" {
  name       = var.keypair_name
  public_key = file(pathexpand(var.keypair_public_key_path))
}

# Image
data "openstack_images_image_v2" "ubuntu_22" {
  name        = var.image_name
  most_recent = true
}

# External network
data "openstack_networking_network_v2" "external_net" {
  name     = "external-network"
  external = true
}

# Private network
resource "openstack_networking_network_v2" "lab3_net" {
  name = "lab3-network"
}

# Subnet
resource "openstack_networking_subnet_v2" "lab3_subnet" {
  name            = "lab3-subnet"
  network_id      = openstack_networking_network_v2.lab3_net.id
  cidr            = "10.0.1.0/24"
  dns_nameservers = ["188.93.16.19", "188.93.17.19"]
}

# Router
resource "openstack_networking_router_v2" "lab3_router" {
  name                = "lab3-router"
  external_network_id = data.openstack_networking_network_v2.external_net.id
}

# Router interface
resource "openstack_networking_router_interface_v2" "lab3_router_iface" {
  router_id = openstack_networking_router_v2.lab3_router.id
  subnet_id = openstack_networking_subnet_v2.lab3_subnet.id
}

# Shared flavor (1 CPU, 2 GB RAM, HDD)
resource "openstack_compute_flavor_v2" "lab3_flavor" {
  name      = "lab3-flavor-${random_string.suffix.result}"
  vcpus     = var.server_vcpus
  ram       = var.server_ram_mb
  disk      = 0
  is_public = false
}

# --- webapp ---

resource "openstack_networking_port_v2" "webapp_port" {
  name       = "webapp-port"
  network_id = openstack_networking_network_v2.lab3_net.id
  fixed_ip {
    subnet_id = openstack_networking_subnet_v2.lab3_subnet.id
  }
}

resource "openstack_blockstorage_volume_v3" "webapp_vol" {
  name              = "webapp-volume"
  size              = var.server_disk_gb
  image_id          = data.openstack_images_image_v2.ubuntu_22.id
  volume_type       = var.volume_type
  availability_zone = var.zone

  lifecycle {
    ignore_changes = [image_id]
  }
}

resource "openstack_compute_instance_v2" "webapp" {
  name              = "webapp"
  flavor_id         = openstack_compute_flavor_v2.lab3_flavor.id
  key_pair          = openstack_compute_keypair_v2.lab3_key.name
  availability_zone = var.zone

  network {
    port = openstack_networking_port_v2.webapp_port.id
  }

  block_device {
    uuid             = openstack_blockstorage_volume_v3.webapp_vol.id
    source_type      = "volume"
    destination_type = "volume"
    boot_index       = 0
  }

  tags = ["preemptible"]

  vendor_options {
    ignore_resize_confirmation = true
  }
}

resource "openstack_networking_floatingip_v2" "webapp_fip" {
  pool = "external-network"
}

resource "openstack_networking_floatingip_associate_v2" "webapp_fip_assoc" {
  port_id     = openstack_networking_port_v2.webapp_port.id
  floating_ip = openstack_networking_floatingip_v2.webapp_fip.address
}

# --- database ---

resource "openstack_networking_port_v2" "db_port" {
  name       = "db-port"
  network_id = openstack_networking_network_v2.lab3_net.id
  fixed_ip {
    subnet_id = openstack_networking_subnet_v2.lab3_subnet.id
  }
}

resource "openstack_blockstorage_volume_v3" "db_vol" {
  name              = "db-volume"
  size              = var.server_disk_gb
  image_id          = data.openstack_images_image_v2.ubuntu_22.id
  volume_type       = var.volume_type
  availability_zone = var.zone

  lifecycle {
    ignore_changes = [image_id]
  }
}

resource "openstack_compute_instance_v2" "database" {
  name              = "database"
  flavor_id         = openstack_compute_flavor_v2.lab3_flavor.id
  key_pair          = openstack_compute_keypair_v2.lab3_key.name
  availability_zone = var.zone

  network {
    port = openstack_networking_port_v2.db_port.id
  }

  block_device {
    uuid             = openstack_blockstorage_volume_v3.db_vol.id
    source_type      = "volume"
    destination_type = "volume"
    boot_index       = 0
  }

  tags = ["preemptible"]

  vendor_options {
    ignore_resize_confirmation = true
  }
}

resource "openstack_networking_floatingip_v2" "db_fip" {
  pool = "external-network"
}

resource "openstack_networking_floatingip_associate_v2" "db_fip_assoc" {
  port_id     = openstack_networking_port_v2.db_port.id
  floating_ip = openstack_networking_floatingip_v2.db_fip.address
}

# Ansible inventory
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/resources/inventory.tmpl", {
    webapp_public_ip    = openstack_networking_floatingip_v2.webapp_fip.address
    db_public_ip        = openstack_networking_floatingip_v2.db_fip.address
    db_private_ip       = openstack_networking_port_v2.db_port.all_fixed_ips[0]
  })
  filename = "${path.module}/../ansible/inventory.ini"
}
