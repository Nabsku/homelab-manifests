locals {
  bom = {
    # tuppr owns the running versions. These seed new nodes and installer tags.
    # A Talos upgrade rewrites the installer tag on each node; match it here.
    # renovate: datasource=docker depName=ghcr.io/siderolabs/talos
    talos_version = "v1.14.8"
    # Preserve the existing configuration, secrets and boot-media contract.
    talos_configuration_version = "v1.13.8"
    # New nodes join at this version; match the KubernetesUpgrade target.
    # renovate: datasource=docker depName=ghcr.io/siderolabs/kubelet
    kubernetes_version = "v1.37.4"
  }

  network = {
    talos_vlan_id  = 110
    mtu            = 1500
    bridge         = "vmbr0"
    gateway        = "10.10.10.1"
    node_subnet    = "10.10.10.0/24"
    api_vip        = "10.10.10.10"
    api_endpoint   = "https://10.10.10.10:6443"
    pod_subnet     = "10.244.0.0/16"
    service_subnet = "10.96.0.0/12"
    # Retained reservations from the dual-stack allocation, not enabled egress.
    # Do not remove them during functional IPv4 rollback or reuse the ranges.
    ipv6_pod_subnet     = "fdcd:339a:53c5:100::/56"
    ipv6_service_subnet = "fdcd:339a:53c5:200::/108"
  }

  physical_hosts = {
    pve1 = {
      proxmox_node     = "pve1"
      legacy_name      = null
      management_ip    = "192.168.4.21"
      iso_datastore_id = "local"
      vm_datastore_id  = "local-lvm"
      identity_status  = "unverified"
      switch_device    = null
      switch_port      = null
    }
    pve2 = {
      proxmox_node     = "pve2"
      legacy_name      = "master2"
      management_ip    = "192.168.4.22"
      iso_datastore_id = "local"
      vm_datastore_id  = "local-lvm"
      identity_status  = "verified"
      switch_device    = "USW Flex 2.5G 5"
      switch_port      = 2
    }
    pve3 = {
      proxmox_node     = "pve3"
      legacy_name      = null
      management_ip    = "192.168.4.23"
      iso_datastore_id = "local"
      vm_datastore_id  = "local-lvm"
      identity_status  = "verified"
      switch_device    = "USW Flex 2.5G 5"
      switch_port      = 3
    }
  }

  kata_worker_name = "worker-kata-pve3"

  nodes = {
    cp-pve1 = {
      host         = "pve1"
      role         = "controlplane"
      vm_id        = 111
      address      = "10.10.10.11"
      mac_address  = "02:00:00:00:01:11"
      cpu_cores    = 4
      memory_mb    = 8192
      disk_size_gb = 100
    }
    worker-pve1 = {
      host         = "pve1"
      role         = "worker"
      vm_id        = 112
      address      = "10.10.10.21"
      mac_address  = "02:00:00:00:01:12"
      cpu_cores    = 6
      memory_mb    = 16384
      disk_size_gb = 500
      pci_mapping  = "pve1-igd"
      longhorn     = true
    }
    cp-pve2 = {
      host         = "pve2"
      role         = "controlplane"
      vm_id        = 121
      address      = "10.10.10.12"
      mac_address  = "02:00:00:00:02:11"
      cpu_cores    = 4
      memory_mb    = 8192
      disk_size_gb = 100
    }
    worker-pve2 = {
      host         = "pve2"
      role         = "worker"
      vm_id        = 122
      address      = "10.10.10.22"
      mac_address  = "02:00:00:00:02:12"
      cpu_cores    = 6
      memory_mb    = 16384
      disk_size_gb = 500
      longhorn     = true
    }
    cp-pve3 = {
      host         = "pve3"
      role         = "controlplane"
      vm_id        = 131
      address      = "10.10.10.13"
      mac_address  = "02:00:00:00:03:11"
      cpu_cores    = 4
      memory_mb    = 8192
      disk_size_gb = 100
    }
    worker-pve3 = {
      host         = "pve3"
      role         = "worker"
      vm_id        = 132
      address      = "10.10.10.23"
      mac_address  = "02:00:00:00:03:12"
      cpu_cores    = 6
      memory_mb    = 16384
      disk_size_gb = 500
      pci_mapping  = "pve3-gpu"
      pci_rom_file = "pve3-radeon-780m-6ddbbfc0.rom"
      longhorn     = true
    }
    (local.kata_worker_name) = {
      host           = "pve3"
      role           = "worker"
      vm_id          = 134
      address        = "10.10.10.204"
      mac_address    = "02:00:00:00:03:14"
      cpu_cores      = 6
      memory_mb      = 16384
      disk_size_gb   = 100
      disk_boot_only = true
    }
  }

  cluster_nodes = local.nodes

  control_plane_nodes = {
    for name, node in local.cluster_nodes : name => node if node.role == "controlplane"
  }

  # Bootstrap is a stateful Talos resource. Keep its existing owner in the
  # topology instead of passing a host selector through a wrapper.
  bootstrap_node_name = "cp-pve3"

  # Use the current guest address for the Talos API connection. Existing pve1
  # VMs are in maintenance mode on their pre-configuration addresses; the
  # machine configuration below moves them to the declared topology addresses.
  vm_state = merge(
    module.proxmox_pve1[0].vms,
    module.proxmox_pve2[0].vms,
    module.proxmox_pve3[0].vms,
  )

  talos_endpoints = {
    for name, node in local.cluster_nodes : name => try(
      [
        for address in flatten(local.vm_state[name].ipv4_addresses) : address
        if address != "127.0.0.1" && can(regex("^10\\.10\\.10\\.", address))
      ][0],
      node.address,
    )
  }

  nodes_by_host = {
    for host_name in keys(local.physical_hosts) : host_name => {
      for node_name, node in local.cluster_nodes : node_name => node if node.host == host_name
    }
  }
}

check "unique_node_identity" {
  assert {
    condition = (
      length(distinct([for node in values(local.nodes) : node.vm_id])) == length(local.nodes) &&
      length(distinct([for node in values(local.nodes) : node.address])) == length(local.nodes) &&
      length(distinct([for node in values(local.nodes) : node.mac_address])) == length(local.nodes)
    )
    error_message = "Every Talos VM must have a cluster-unique VM ID, IP address, and MAC address."
  }
}

check "bootstrap_node_is_control_plane" {
  assert {
    condition     = contains(keys(local.control_plane_nodes), local.bootstrap_node_name)
    error_message = "The Talos bootstrap resource must use a configured control-plane node."
  }
}
