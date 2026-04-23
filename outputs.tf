output "big_ip_a_mgmt_public_ip" {
  value = oci_core_instance.big_ip_a.public_ip
}

output "big_ip_b_mgmt_public_ip" {
  value = oci_core_instance.big_ip_b_new.public_ip
}

output "big_ip_a_mgmt_url" {
  value = "https://${oci_core_instance.big_ip_a.public_ip}"
}

output "big_ip_b_mgmt_url" {
  value = "https://${oci_core_instance.big_ip_b_new.public_ip}"
}
