output "ansible_inventory" {
  value = local_file.AnsibleInventory.filename
}

output "ansible_variables" {
  value = local_file.AnsibleVariables.filename
}

output "ansible_config" {
  value = local_file.AnsibleConfig.filename
}

output "columnstore_nodes" {
  description = "Details of the columnstore nodes"
  value = local.columnstore_nodes
}

output "maxscale_nodes" {
  description = "Details of the maxscale nodes"
  value = local.maxscale_nodes
}

output "ssh_key_file" {
  description = "Path to SSH key file"
  value = var.ssh_key_file
}

output "columnstore_public_addresses" {
  description = "Public DNS and IP of each ColumnStore node"
  value = {
    for i in range(0, length(aws_instance.columnstore_node)) :
    "mcs${i + 1}" => {
      public_dns = aws_instance.columnstore_node[i].public_dns
      public_ip  = aws_instance.columnstore_node[i].public_ip
    }
  }
}

output "maxscale_public_addresses" {
  description = "Public DNS and IP of each MaxScale instance"
  value = {
    for i in range(0, length(aws_instance.maxscale_instance)) :
    "mx${i + 1}" => {
      public_dns = aws_instance.maxscale_instance[i].public_dns
      public_ip  = aws_instance.maxscale_instance[i].public_ip
    }
  }
}

locals {
  columnstore_nodes = [
    for i in range(0, length(aws_instance.columnstore_node)) :
    {
      name        = "mcs${i+1}"
      public_dns  = aws_instance.columnstore_node[i].public_dns
      private_dns = aws_instance.columnstore_node[i].private_dns
      private_ip  = aws_instance.columnstore_node[i].private_ip
      id          = aws_instance.columnstore_node[i].id
    }
  ]

  maxscale_nodes = [
    for i in range(0, length(aws_instance.maxscale_instance)) :
    {
      name        = "mx${i+1}"
      public_dns  = aws_instance.maxscale_instance[i].public_dns
      private_dns = aws_instance.maxscale_instance[i].private_dns
      private_ip  = aws_instance.maxscale_instance[i].private_ip
      id          = aws_instance.maxscale_instance[i].id
    }
  ]
}

resource "local_file" "AnsibleInventory" {
  content = templatefile("terraform_includes/inventory.tmpl",
    {
      columnstore_nodes = local.columnstore_nodes,
      maxscale_nodes    = local.maxscale_nodes
    }
  )
  filename = "inventory/hosts"
}

resource "local_file" "AnsibleVariables" {
  content = templatefile("terraform_includes/all.tmpl",
    {
      admin_pass               = var.admin_pass,
      admin_user               = var.admin_user,
      aws_access_key           = var.aws_access_key,
      aws_region               = var.aws_region,
      aws_secret_key           = var.aws_secret_key,
      aws_zone                 = var.aws_zone,
      ssh_key_file             = var.ssh_key_file,
      cej_pass                 = var.cej_pass,
      cej_user                 = var.cej_user,
      cmapi_key                = var.cmapi_key,
      mariadb_enterprise_token = var.mariadb_enterprise_token,
      mariadb_version          = var.mariadb_version,
      maxscale_pass            = var.maxscale_pass,
      maxscale_user            = var.maxscale_user,
      maxscale_version         = var.maxscale_version,
      deployment_prefix        = var.deployment_prefix,
      pcs_pass                 = var.pcs_pass,
      repli_pass               = var.repli_pass,
      repli_user               = var.repli_user,
      s3_bucket                = var.use_s3 ? aws_s3_bucket.s3_bucket[0].id : "",
      s3_domain                = var.s3_domain,
      s3_ssl_disable           = var.s3_ssl_disable,
      s3_use_http              = var.s3_use_http,
      use_s3                   = var.use_s3,
      aws_mariadb_instance_size= var.aws_mariadb_instance_size,
      aws_maxscale_instance_size= var.aws_maxscale_instance_size,
      mariadb_has_nvme         = can(regex("d\\.metal", var.aws_mariadb_instance_size)) ? true : false,
      cs_package_manager_custom_version = var.cs_package_manager_custom_version,
      cs_package_manager_dev_product = var.cs_package_manager_dev_product,
      dev_drone_key            = var.dev_drone_key,
      reboot                   = var.reboot,
      create_shared_efs        = var.create_shared_efs,
      shared_efs_volume_id     = var.create_shared_efs ? aws_efs_file_system.shared_efs[0].id : "",
      shared_efs_mount_point   = var.shared_efs_mount_point,
      shared_efs_include_dev_host = var.shared_efs_include_dev_host,
      shared_efs_dns_name      = var.create_shared_efs ? aws_efs_file_system.shared_efs[0].dns_name : "",
      internal_efs_enabled     = var.use_s3 ? false : true,
      internal_efs_dns_name    = var.use_s3 ? "" : aws_efs_file_system.internal_efs[0].dns_name,
      sentry_dsn               = var.sentry_dsn,
    }
  )
  filename = "inventory/group_vars/all.yml"
}

resource "local_file" "AnsibleConfig" {
  content = templatefile("terraform_includes/ansible.tmpl",
    {
      ssh_key_file = var.ssh_key_file
    }
  )
  filename = "ansible.cfg"
}
