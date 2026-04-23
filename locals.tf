
locals {
  ssh_private_key_path   = pathexpand(var.ssh_private_key_path)
  ssh_public_key_content = var.ssh_public_key != "" ? var.ssh_public_key : file("${local.ssh_private_key_path}.pub")

  external_floating_self_ip_calc = var.external_floating_self_ip != null ? var.external_floating_self_ip : cidrhost(var.external_subnet_cidr, 202)
  internal_floating_self_ip_calc = var.internal_floating_self_ip != null ? var.internal_floating_self_ip : cidrhost(var.internal_subnet_cidr, 202)

  # Management IPs are known up-front (from vars or computed) so we can pair deviceTrust
  # in DO without creating a circular dep between the two instances.
  bigip_a_mgmt_ip_calc = var.big_ip_a_mgmt_ip != null ? var.big_ip_a_mgmt_ip : cidrhost(var.management_subnet_cidr, 2)
  bigip_b_mgmt_ip_calc = var.big_ip_b_mgmt_ip != null ? var.big_ip_b_mgmt_ip : cidrhost(var.management_subnet_cidr, 3)

  external_mask = split("/", var.external_subnet_cidr)[1]
  internal_mask = split("/", var.internal_subnet_cidr)[1]
  ha_mask       = split("/", var.ha_subnet_cidr)[1]

  # OCI FQDN format: hostname.subnet_dns_label.vcn_dns_label.oraclevcn.com
  bigip_a_hostname = "bigip-a.mgmt.f5vcn.oraclevcn.com"
  bigip_b_hostname = "bigip-b.mgmt.f5vcn.oraclevcn.com"

  do_a_json = templatefile("${path.module}/templates/do.json.tpl", {
    hostname                  = local.bigip_a_hostname
    bigip_a_hostname          = local.bigip_a_hostname
    bigip_b_hostname          = local.bigip_b_hostname
    remote_mgmt_ip            = local.bigip_b_mgmt_ip_calc
    ssh_public_key            = local.ssh_public_key_content
    admin_password            = local.admin_password
    reg_key                   = var.reg_key_a
    external_self_ip          = var.external_self_ip_a != null ? var.external_self_ip_a : cidrhost(var.external_subnet_cidr, 2)
    internal_self_ip          = var.internal_self_ip_a != null ? var.internal_self_ip_a : cidrhost(var.internal_subnet_cidr, 2)
    ha_self_ip                = var.big_ip_a_ha_ip != null ? var.big_ip_a_ha_ip : cidrhost(var.ha_subnet_cidr, 2)
    external_floating_self_ip = local.external_floating_self_ip_calc
    internal_floating_self_ip = local.internal_floating_self_ip_calc
    external_mask             = local.external_mask
    internal_mask             = local.internal_mask
    ha_mask                   = local.ha_mask
    default_gw                = var.default_gw != null ? var.default_gw : cidrhost(var.external_subnet_cidr, 1)
  })

  do_b_json = templatefile("${path.module}/templates/do.json.tpl", {
    hostname                  = local.bigip_b_hostname
    bigip_a_hostname          = local.bigip_a_hostname
    bigip_b_hostname          = local.bigip_b_hostname
    remote_mgmt_ip            = local.bigip_a_mgmt_ip_calc
    ssh_public_key            = local.ssh_public_key_content
    admin_password            = local.admin_password
    reg_key                   = var.reg_key_b
    external_self_ip          = var.external_self_ip_b != null ? var.external_self_ip_b : cidrhost(var.external_subnet_cidr, 3)
    internal_self_ip          = var.internal_self_ip_b != null ? var.internal_self_ip_b : cidrhost(var.internal_subnet_cidr, 3)
    ha_self_ip                = var.big_ip_b_ha_ip != null ? var.big_ip_b_ha_ip : cidrhost(var.ha_subnet_cidr, 3)
    external_floating_self_ip = local.external_floating_self_ip_calc
    internal_floating_self_ip = local.internal_floating_self_ip_calc
    external_mask             = local.external_mask
    internal_mask             = local.internal_mask
    ha_mask                   = local.ha_mask
    default_gw                = var.default_gw != null ? var.default_gw : cidrhost(var.external_subnet_cidr, 1)
  })
}
