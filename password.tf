
resource "random_password" "admin" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

locals {
  admin_password = var.admin_password != null ? var.admin_password : random_password.admin.result
}

output "admin_password" {
  value     = local.admin_password
  sensitive = true
}
