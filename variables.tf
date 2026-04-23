variable "tenancy_ocid" {
  description = "OCID of the tenancy"
  type        = string
}

variable "region" {
  default = "us-phoenix-1"
}

variable "compartment_id" {
  description = "OCID of the compartment"
  type        = string
}

variable "vcn_cidr" {
  default = "10.0.0.0/16"
}

variable "management_subnet_cidr" {
  default = "10.0.0.0/24"
}

variable "external_subnet_cidr" {
  default = "10.0.1.0/24"
}

variable "internal_subnet_cidr" {
  default = "10.0.2.0/24"
}

variable "ha_subnet_cidr" {
  default = "10.0.3.0/24"
}

variable "allowed_cidr" {
  description = "CIDR block to allow traffic from"
  default     = "0.0.0.0/0"
}

variable "bucket_name" {
  default = "bigip-images"
}

variable "qcow2_filename" {
  default = "BIGIP-17.5.1.5-0.0.6.qcow2"
}

variable "instance_shape" {
  default = "VM.Standard2.4"
}

variable "freeform_tags" {
  type = map(string)
  default = {
    "owner"   = "jchambers"
    "project" = "bigip-ha-via-api"
  }
}

variable "big_ip_a_mgmt_ip" { default = null }
variable "big_ip_a_ext_ip" { default = null }
variable "big_ip_a_int_ip" { default = null }
variable "big_ip_a_ha_ip" { default = null }

variable "big_ip_b_mgmt_ip" { default = null }
variable "big_ip_b_ext_ip" { default = null }
variable "big_ip_b_int_ip" { default = null }
variable "big_ip_b_ha_ip" { default = null }


variable "ssh_public_key" {
  description = "SSH public key provisioned to the BIG-IP admin user. Defaults to reading var.ssh_private_key_path with .pub suffix from disk if empty."
  type        = string
  default     = ""
}

variable "ssh_private_key_path" {
  description = "Path to the SSH private key used to read the matching .pub for ssh_public_key."
  type        = string
  default     = "~/.ssh/id_rsa"
}

variable "admin_password" {
  description = "Admin password for BIG-IP instances"
  type        = string
  default     = null
}

variable "reg_key_a" {
  description = "BIG-IP Registration Key for Instance A"
  type        = string
  default     = null
}

variable "reg_key_b" {
  description = "BIG-IP Registration Key for Instance B"
  type        = string
  default     = null
}

variable "external_self_ip_a" {
  description = "External Self IP for BIG-IP A"
  type        = string
  default     = null
}

variable "internal_self_ip_a" {
  description = "Internal Self IP for BIG-IP A"
  type        = string
  default     = null
}

variable "external_self_ip_b" {
  description = "External Self IP for BIG-IP B"
  type        = string
  default     = null
}

variable "internal_self_ip_b" {
  description = "Internal Self IP for BIG-IP B"
  type        = string
  default     = null
}

variable "external_floating_self_ip" {
  description = "External Floating Self IP"
  type        = string
  default     = null
}

variable "internal_floating_self_ip" {
  description = "Internal Floating Self IP"
  type        = string
  default     = null
}

variable "default_gw" {
  description = "Default Gateway"
  type        = string
  default     = null
}
