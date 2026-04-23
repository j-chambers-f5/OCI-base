
locals {
  do_a_rendered = templatefile("${path.module}/templates/cloud-init.yaml", {
    do_json        = base64encode(local.do_a_json)
    admin_password = local.admin_password
  })

  do_b_rendered = templatefile("${path.module}/templates/cloud-init.yaml", {
    do_json        = base64encode(local.do_b_json)
    admin_password = local.admin_password
  })
}


