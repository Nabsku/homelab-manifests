# Disposable Debian VMs for the QuePaxa write-path benchmark: one per Proxmox
# host so each replica sits in its own failure domain. Sized to fit pve2's
# free memory (about 7 GiB on 2026-11-20). Remove an entry to destroy its VM.
locals {
  bench = {
    image = {
      url       = "https://cloud.debian.org/images/cloud/trixie/20261116-2664/debian-13-genericcloud-amd64-20261116-2664.qcow2"
      file_name = "debian-13-genericcloud-amd64-20261116-2664.qcow2"
      sha512    = "37cb32b320820417eb04b335afcf489bfb4cecce4a957190d09cb2bffbe02b56a1cadd62d78c6ead92aa7839d5ea65e4260f994bbb4b54490df59fdf11ee1d97"
    }

    ssh_public_keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILtbLjDiHjfsThyt3Gtw7kzcnjKJxUCOfi74xQfujSaK",
    ]

    # Static addresses outside the UniFi Talos VLAN DHCP range (.24-.63) and
    # the Cilium load-balancer pool (.128/26).
    vms = {
      pve1 = { name = "qp-bench-pve1", vm_id = 113, address = "10.10.10.201", mac_address = "02:00:00:00:01:13", cpu_cores = 4, memory_mb = 4096, disk_size_gb = 40 }
      pve2 = { name = "qp-bench-pve2", vm_id = 123, address = "10.10.10.202", mac_address = "02:00:00:00:02:13", cpu_cores = 4, memory_mb = 4096, disk_size_gb = 40 }
      pve3 = { name = "qp-bench-pve3", vm_id = 133, address = "10.10.10.203", mac_address = "02:00:00:00:03:13", cpu_cores = 4, memory_mb = 4096, disk_size_gb = 40 }
    }

    network = {
      bridge     = local.network.bridge
      vlan_id    = local.network.talos_vlan_id
      mtu        = local.network.mtu
      prefix_len = tonumber(split("/", local.network.node_subnet)[1])
      gateway    = local.network.gateway
    }
  }
}

module "bench_pve1" {
  source    = "./modules/bench-vm"
  providers = { proxmox = proxmox.pve1 }

  host            = local.physical_hosts.pve1
  vm              = local.bench.vms.pve1
  image           = local.bench.image
  network         = local.bench.network
  ssh_public_keys = local.bench.ssh_public_keys
}

module "bench_pve2" {
  source    = "./modules/bench-vm"
  providers = { proxmox = proxmox.pve2 }

  host            = local.physical_hosts.pve2
  vm              = local.bench.vms.pve2
  image           = local.bench.image
  network         = local.bench.network
  ssh_public_keys = local.bench.ssh_public_keys
}

module "bench_pve3" {
  source    = "./modules/bench-vm"
  providers = { proxmox = proxmox.pve3 }

  host            = local.physical_hosts.pve3
  vm              = local.bench.vms.pve3
  image           = local.bench.image
  network         = local.bench.network
  ssh_public_keys = local.bench.ssh_public_keys
}

check "bench_identity_is_distinct" {
  assert {
    condition = (
      length(setintersection([for vm in values(local.bench.vms) : vm.vm_id], [for node in values(local.nodes) : node.vm_id])) == 0 &&
      length(setintersection([for vm in values(local.bench.vms) : vm.address], [for node in values(local.nodes) : node.address])) == 0 &&
      length(setintersection([for vm in values(local.bench.vms) : vm.mac_address], [for node in values(local.nodes) : node.mac_address])) == 0
    )
    error_message = "Benchmark VMs must not reuse a Talos node's VM ID, address, or MAC address."
  }
}
