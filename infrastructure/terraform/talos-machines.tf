locals {
  # Reserve Longhorn's hugepages before kubelet reads node capacity.
  talos_longhorn_boot_args = ["hugepagesz=2M", "hugepages=1024"]
  talos_serial_boot_args   = ["console=ttyS0,115200n8", "talos.dashboard.disabled=1"]
  talos_kata_boot_args     = ["talos.config=metal-iso"]
  talos_kata_extensions    = ["siderolabs/kata-containers", "siderolabs/qemu-guest-agent"]
}

# Keep the serial installer separate from the retained bootstrap ISO and config.
resource "talos_image_factory_schematic" "control_plane_serial" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = local.talos_serial_boot_args
      systemExtensions = {
        officialExtensions = local.talos_base_extensions
      }
    }
  })
}

data "talos_image_factory_urls" "os" {
  talos_version = local.bom.talos_version
  schematic_id  = talos_image_factory_schematic.control_plane_serial.id
  platform      = "metal"
  architecture  = "amd64"
}

resource "talos_image_factory_schematic" "worker_pve1_i915" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = concat(local.talos_longhorn_boot_args, local.talos_serial_boot_args)
      systemExtensions = {
        officialExtensions = concat(local.talos_base_extensions, ["siderolabs/i915", "siderolabs/soci-snapshotter"])
      }
    }
  })
}

data "talos_image_factory_urls" "worker_pve1_i915" {
  talos_version = local.bom.talos_version
  schematic_id  = talos_image_factory_schematic.worker_pve1_i915.id
  platform      = "metal"
  architecture  = "amd64"
}

resource "talos_image_factory_schematic" "worker_pve2_soci" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = concat(local.talos_longhorn_boot_args, local.talos_serial_boot_args)
      systemExtensions = {
        officialExtensions = concat(local.talos_base_extensions, ["siderolabs/soci-snapshotter"])
      }
    }
  })
}

data "talos_image_factory_urls" "worker_pve2_soci" {
  talos_version = local.bom.talos_version
  schematic_id  = talos_image_factory_schematic.worker_pve2_soci.id
  platform      = "metal"
  architecture  = "amd64"
}

resource "talos_image_factory_schematic" "worker_pve3_amdgpu" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = concat(local.talos_longhorn_boot_args, local.talos_serial_boot_args)
      systemExtensions = {
        officialExtensions = concat(local.talos_base_extensions, ["siderolabs/amdgpu", "siderolabs/soci-snapshotter"])
      }
    }
  })
}

data "talos_image_factory_urls" "worker_pve3_amdgpu" {
  talos_version = local.bom.talos_version
  schematic_id  = talos_image_factory_schematic.worker_pve3_amdgpu.id
  platform      = "metal"
  architecture  = "amd64"
}

resource "talos_image_factory_schematic" "worker_kata_pve3" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = local.talos_kata_boot_args
      systemExtensions = {
        officialExtensions = local.talos_kata_extensions
      }
    }
  })
}

resource "talos_image_factory_schematic" "worker_kata_pve3_serial" {
  schematic = yamlencode({
    customization = {
      extraKernelArgs = concat(local.talos_kata_boot_args, local.talos_longhorn_boot_args, local.talos_serial_boot_args)
      systemExtensions = {
        officialExtensions = concat(local.talos_base_extensions, ["siderolabs/kata-containers"])
      }
    }
  })
}

data "talos_image_factory_urls" "worker_kata_pve3_serial" {
  talos_version = local.bom.talos_version
  schematic_id  = talos_image_factory_schematic.worker_kata_pve3_serial.id
  platform      = "metal"
  architecture  = "amd64"
}

# The installer each node runs, so in-place upgrades keep its extensions.
locals {
  talos_installer_images = {
    "cp-pve1"          = data.talos_image_factory_urls.os.urls.installer
    "cp-pve2"          = data.talos_image_factory_urls.os.urls.installer
    "cp-pve3"          = data.talos_image_factory_urls.os.urls.installer
    "worker-pve1"      = data.talos_image_factory_urls.worker_pve1_i915.urls.installer
    "worker-pve2"      = data.talos_image_factory_urls.worker_pve2_soci.urls.installer
    "worker-pve3"      = data.talos_image_factory_urls.worker_pve3_amdgpu.urls.installer
    "worker-kata-pve1" = data.talos_image_factory_urls.worker_kata_pve3_serial.urls.installer
    "worker-kata-pve3" = data.talos_image_factory_urls.worker_kata_pve3_serial.urls.installer
  }
}

# tuppr owns the running Talos and Kubernetes versions. These resources only
# apply machine configuration.
resource "talos_machine" "cp_pve2" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["cp-pve2"].machine_configuration
  endpoint                        = local.talos_endpoints["cp-pve2"]
  node                            = local.talos_endpoints["cp-pve2"]
  ignore_kubernetes_upgrade_drift = true

  # Start the ordered configuration chain only after the VMs exist.
  depends_on = [module.proxmox_pve1, module.proxmox_pve2, module.proxmox_pve3]
}

resource "talos_machine" "cp_pve3" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["cp-pve3"].machine_configuration
  endpoint                        = local.talos_endpoints["cp-pve3"]
  node                            = local.talos_endpoints["cp-pve3"]
  ignore_kubernetes_upgrade_drift = true

  depends_on = [talos_machine.cp_pve2]
}

resource "talos_machine" "cp_pve1" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["cp-pve1"].machine_configuration
  endpoint                        = local.talos_endpoints["cp-pve1"]
  node                            = local.talos_endpoints["cp-pve1"]
  ignore_kubernetes_upgrade_drift = true

  depends_on = [talos_machine.cp_pve3]
}

resource "talos_machine" "worker_pve2" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["worker-pve2"].machine_configuration
  endpoint                        = local.talos_endpoints["worker-pve2"]
  node                            = local.talos_endpoints["worker-pve2"]
  ignore_kubernetes_upgrade_drift = true

  depends_on = [talos_machine.cp_pve1]
}

resource "talos_machine" "worker_pve3" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["worker-pve3"].machine_configuration
  endpoint                        = local.talos_endpoints["worker-pve3"]
  node                            = local.talos_endpoints["worker-pve3"]
  ignore_kubernetes_upgrade_drift = true

  depends_on = [talos_machine.worker_pve2]
}

resource "talos_machine" "worker_pve1" {
  client_configuration            = talos_machine_secrets.cluster.client_configuration
  machine_configuration           = data.talos_machine_configuration.node["worker-pve1"].machine_configuration
  endpoint                        = local.talos_endpoints["worker-pve1"]
  node                            = local.talos_endpoints["worker-pve1"]
  ignore_kubernetes_upgrade_drift = true

  depends_on = [talos_machine.worker_pve3]
}

resource "talos_machine" "worker_kata_pve3" {
  client_configuration  = talos_machine_secrets.cluster.client_configuration
  machine_configuration = data.talos_machine_configuration.node["worker-kata-pve3"].machine_configuration
  # The control-plane API authenticates and proxies requests to the worker.
  endpoint                        = local.control_plane_nodes[local.bootstrap_node_name].address
  node                            = local.nodes["worker-kata-pve3"].address
  ignore_kubernetes_upgrade_drift = true
}
# First install uses the verified maintenance IP, not the final static address.
resource "talos_machine" "worker_kata_pve1" {
  client_configuration  = talos_machine_secrets.cluster.client_configuration
  machine_configuration = data.talos_machine_configuration.node["worker-kata-pve1"].machine_configuration
  # The control-plane API authenticates and proxies requests to the worker.
  endpoint                        = local.control_plane_nodes[local.bootstrap_node_name].address
  node                            = local.nodes["worker-kata-pve1"].address
  ignore_kubernetes_upgrade_drift = true
}
