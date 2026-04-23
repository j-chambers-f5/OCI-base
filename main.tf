provider "oci" {
  auth                = "SecurityToken"
  config_file_profile = "DEFAULT"
  region              = var.region
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

resource "oci_core_vcn" "f5_vcn" {
  cidr_block     = var.vcn_cidr
  compartment_id = var.compartment_id
  display_name   = "F5-VCN"
  dns_label      = "f5vcn"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_subnet" "management" {
  cidr_block     = var.management_subnet_cidr
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.f5_vcn.id
  display_name   = "Management"
  dns_label      = "mgmt"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_subnet" "external" {
  cidr_block     = var.external_subnet_cidr
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.f5_vcn.id
  display_name   = "External"
  dns_label      = "ext"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_subnet" "internal" {
  cidr_block                 = var.internal_subnet_cidr
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.f5_vcn.id
  display_name               = "Internal"
  dns_label                  = "int"
  prohibit_public_ip_on_vnic = true
  freeform_tags              = var.freeform_tags
}

resource "oci_core_subnet" "ha" {
  cidr_block                 = var.ha_subnet_cidr
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.f5_vcn.id
  display_name               = "HA"
  dns_label                  = "ha"
  prohibit_public_ip_on_vnic = true
  freeform_tags              = var.freeform_tags
}

resource "oci_core_default_security_list" "default_list" {
  manage_default_resource_id = oci_core_vcn.f5_vcn.default_security_list_id
  freeform_tags              = var.freeform_tags

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  # Allow all traffic within the VCN for BIG-IP HA communication
  ingress_security_rules {
    protocol = "all"
    source   = var.vcn_cidr
  }

  ingress_security_rules {
    protocol = "6"
    source   = var.allowed_cidr
    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol = "1"
    source   = var.allowed_cidr
  }

  ingress_security_rules {
    protocol = "6"
    source   = var.allowed_cidr
    tcp_options {
      min = 443
      max = 443
    }
  }

  ingress_security_rules {
    protocol = "6"
    source   = var.allowed_cidr
    tcp_options {
      min = 4353
      max = 4353
    }
  }

  ingress_security_rules {
    protocol = "6"
    source   = var.allowed_cidr
    tcp_options {
      min = 6699
      max = 6699
    }
  }

  ingress_security_rules {
    protocol = "17"
    source   = var.allowed_cidr
    udp_options {
      min = 1026
      max = 1026
    }
  }
}

resource "oci_core_internet_gateway" "f5_ig" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.f5_vcn.id
  display_name   = "F5-Internet-Gateway"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_default_route_table" "default_route_table" {
  manage_default_resource_id = oci_core_vcn.f5_vcn.default_route_table_id
  freeform_tags              = var.freeform_tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.f5_ig.id
  }
}

locals {
  qcow2_local_path = "${path.module}/images/${var.qcow2_filename}"
}

resource "null_resource" "prepare_image" {
  triggers = {
    qcow2_filename = var.qcow2_filename
  }

  provisioner "local-exec" {
    command = "sudo QCOW2_FILENAME=${local.qcow2_local_path} ./scripts/create_image.sh"
  }
}

data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.compartment_id
}

resource "oci_objectstorage_bucket" "bigip_images" {
  compartment_id = var.compartment_id
  name           = var.bucket_name
  namespace      = data.oci_objectstorage_namespace.ns.namespace
}

resource "oci_objectstorage_object" "bigip_qcow2" {
  bucket     = oci_objectstorage_bucket.bigip_images.name
  namespace  = data.oci_objectstorage_namespace.ns.namespace
  object     = var.qcow2_filename
  source     = local.qcow2_local_path
  depends_on = [null_resource.prepare_image]

  timeouts {
    create = "2h"
  }

  lifecycle {
    ignore_changes = [source, content_md5]
  }
}

resource "oci_core_image" "bigip_image" {
  compartment_id = var.compartment_id
  display_name   = "BIG-IP Image"
  launch_mode    = "PARAVIRTUALIZED"
  freeform_tags  = var.freeform_tags

  image_source_details {
    source_type    = "objectStorageTuple"
    bucket_name    = oci_objectstorage_bucket.bigip_images.name
    namespace_name = data.oci_objectstorage_namespace.ns.namespace
    object_name    = oci_objectstorage_object.bigip_qcow2.object
  }

  depends_on = [oci_objectstorage_object.bigip_qcow2]
}

# BIG-IP Instance A
resource "oci_core_instance" "big_ip_a" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  display_name        = "BIG-IP-A"
  shape               = var.instance_shape
  freeform_tags       = var.freeform_tags

  create_vnic_details {
    subnet_id        = oci_core_subnet.management.id
    display_name     = "Management"
    assign_public_ip = true
    private_ip       = local.bigip_a_mgmt_ip_calc
    freeform_tags    = var.freeform_tags
  }

  source_details {
    source_type = "image"
    source_id   = oci_core_image.bigip_image.id
  }

  metadata = {
    user_data = base64encode(local.do_a_rendered)
  }
}

# External VNIC A
resource "oci_core_vnic_attachment" "external_vnic_attachment" {
  instance_id  = oci_core_instance.big_ip_a.id
  display_name = "External"

  create_vnic_details {
    subnet_id              = oci_core_subnet.external.id
    display_name           = "External"
    assign_public_ip       = true
    private_ip             = var.big_ip_a_ext_ip != null ? var.big_ip_a_ext_ip : cidrhost(var.external_subnet_cidr, 2)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}

# Internal VNIC A
resource "oci_core_vnic_attachment" "internal_vnic_attachment" {
  instance_id  = oci_core_instance.big_ip_a.id
  display_name = "Internal"

  create_vnic_details {
    subnet_id              = oci_core_subnet.internal.id
    display_name           = "Internal"
    assign_public_ip       = false
    private_ip             = var.big_ip_a_int_ip != null ? var.big_ip_a_int_ip : cidrhost(var.internal_subnet_cidr, 2)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}

# HA VNIC A
resource "oci_core_vnic_attachment" "ha_vnic_attachment" {
  instance_id  = oci_core_instance.big_ip_a.id
  display_name = "HA"

  create_vnic_details {
    subnet_id              = oci_core_subnet.ha.id
    display_name           = "HA"
    assign_public_ip       = false
    private_ip             = var.big_ip_a_ha_ip != null ? var.big_ip_a_ha_ip : cidrhost(var.ha_subnet_cidr, 2)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}


# BIG-IP Instance B
resource "oci_core_instance" "big_ip_b_new" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  display_name        = "BIG-IP-B-NEW"
  shape               = var.instance_shape
  freeform_tags       = var.freeform_tags

  create_vnic_details {
    subnet_id        = oci_core_subnet.management.id
    display_name     = "Management"
    assign_public_ip = true
    private_ip       = local.bigip_b_mgmt_ip_calc
    freeform_tags    = var.freeform_tags
  }

  source_details {
    source_type = "image"
    source_id   = oci_core_image.bigip_image.id
  }

  metadata = {
    user_data = base64encode(local.do_b_rendered)
  }
}

# External VNIC B
resource "oci_core_vnic_attachment" "external_vnic_attachment_b" {
  instance_id  = oci_core_instance.big_ip_b_new.id
  display_name = "External"

  create_vnic_details {
    subnet_id              = oci_core_subnet.external.id
    display_name           = "External"
    assign_public_ip       = true
    private_ip             = var.big_ip_b_ext_ip != null ? var.big_ip_b_ext_ip : cidrhost(var.external_subnet_cidr, 3)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}

# Internal VNIC B
resource "oci_core_vnic_attachment" "internal_vnic_attachment_b" {
  instance_id  = oci_core_instance.big_ip_b_new.id
  display_name = "Internal"

  create_vnic_details {
    subnet_id              = oci_core_subnet.internal.id
    display_name           = "Internal"
    assign_public_ip       = false
    private_ip             = var.big_ip_b_int_ip != null ? var.big_ip_b_int_ip : cidrhost(var.internal_subnet_cidr, 3)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}

# HA VNIC B
resource "oci_core_vnic_attachment" "ha_vnic_attachment_b" {
  instance_id  = oci_core_instance.big_ip_b_new.id
  display_name = "HA"

  create_vnic_details {
    subnet_id              = oci_core_subnet.ha.id
    display_name           = "HA"
    assign_public_ip       = false
    private_ip             = var.big_ip_b_ha_ip != null ? var.big_ip_b_ha_ip : cidrhost(var.ha_subnet_cidr, 3)
    skip_source_dest_check = true
    freeform_tags          = var.freeform_tags
  }
}
