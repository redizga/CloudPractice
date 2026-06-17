output "webapp_ssh" {
  value = "ssh root@${openstack_networking_floatingip_v2.webapp_fip.address}"
}

output "database_ssh" {
  value = "ssh root@${openstack_networking_floatingip_v2.db_fip.address}"
}

output "webapp_url" {
  value = "http://${openstack_networking_floatingip_v2.webapp_fip.address}"
}
