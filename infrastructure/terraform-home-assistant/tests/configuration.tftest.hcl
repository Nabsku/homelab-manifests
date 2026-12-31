mock_provider "proxmox" {
  mock_resource "proxmox_virtual_environment_file" {
    defaults = {
      id = "test-import:import/haos.qcow2"
    }
  }
}

variables {
  proxmox_endpoint = "https://pve.example.invalid:8006/"
  state_passphrase = "not-a-real-state-passphrase"
  vm = {
    id                  = 900
    node_name           = "test-host"
    pool_id             = "test-pool"
    vm_datastore_id     = "test-disks"
    import_datastore_id = "test-import"
    bridge              = "vmbr0"
    vlan_id             = 42
  }
}

run "stage_without_connecting_or_starting" {
  command = plan

  assert {
    condition = (
      proxmox_virtual_environment_file.haos.content_type == "import" &&
      proxmox_virtual_environment_file.haos.datastore_id == var.vm.import_datastore_id &&
      !proxmox_virtual_environment_file.haos.overwrite &&
      proxmox_virtual_environment_file.haos.source_file[0].path == "/haos-image/${local.image_name}" &&
      proxmox_virtual_environment_file.haos.source_file[0].checksum == local.image.qcow2_sha256
    )
    error_message = "Upload only the verified QCOW2 without overwriting an existing import."
  }

  assert {
    condition = (
      proxmox_virtual_environment_vm.haos.node_name == var.vm.node_name &&
      proxmox_virtual_environment_vm.haos.vm_id == var.vm.id &&
      proxmox_virtual_environment_vm.haos.pool_id == var.vm.pool_id &&
      proxmox_virtual_environment_vm.haos.bios == "ovmf" &&
      !proxmox_virtual_environment_vm.haos.efi_disk[0].pre_enrolled_keys &&
      proxmox_virtual_environment_vm.haos.boot_order[0] == "scsi0" &&
      proxmox_virtual_environment_vm.haos.disk[0].interface == "scsi0" &&
      proxmox_virtual_environment_vm.haos.disk[0].import_from == proxmox_virtual_environment_file.haos.id &&
      proxmox_virtual_environment_vm.haos.disk[0].size == 32 &&
      proxmox_virtual_environment_vm.haos.disk[0].backup
    )
    error_message = "HAOS must boot the backup-eligible disk via UEFI without Secure Boot."
  }

  assert {
    condition = (
      proxmox_virtual_environment_vm.haos.protection &&
      !proxmox_virtual_environment_vm.haos.started &&
      !proxmox_virtual_environment_vm.haos.on_boot &&
      length(proxmox_virtual_environment_vm.haos.network_device) == 1 &&
      proxmox_virtual_environment_vm.haos.network_device[0].disconnected &&
      proxmox_virtual_environment_vm.haos.network_device[0].vlan_id == var.vm.vlan_id &&
      length(proxmox_backup_job.haos) == 0
    )
    error_message = "An unapproved VM must stay stopped and disconnected, with no unsolicited backup job."
  }
}

run "enable_only_the_selected_vm_and_backup" {
  command = plan

  variables {
    start = true
    backup = {
      datastore_id = "test-off-host-backups"
      schedule     = "daily"
      keep_last    = 3
    }
  }

  assert {
    condition = (
      proxmox_virtual_environment_vm.haos.started &&
      proxmox_virtual_environment_vm.haos.on_boot &&
      !proxmox_virtual_environment_vm.haos.network_device[0].disconnected
    )
    error_message = "Explicit activation must connect, start and enable autostart for HAOS."
  }

  assert {
    condition = (
      proxmox_backup_job.haos[0].enabled &&
      proxmox_backup_job.haos[0].all != true &&
      proxmox_backup_job.haos[0].mode == "snapshot" &&
      proxmox_backup_job.haos[0].schedule == var.backup.schedule &&
      proxmox_backup_job.haos[0].storage == var.backup.datastore_id &&
      length(proxmox_backup_job.haos[0].vmid) == 1 &&
      proxmox_backup_job.haos[0].vmid[0] == tostring(var.vm.id) &&
      proxmox_backup_job.haos[0].prune_backups["keep-last"] == tostring(var.backup.keep_last)
    )
    error_message = "The optional job must back up only HAOS to the selected store with explicit retention."
  }
}
