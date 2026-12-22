# tofu test (in proxmox): adding or removing a VM must not change the ID of the
# others, because the provider replaces a VM whose ID changes.

mock_provider "proxmox" {
  mock_resource "proxmox_virtual_environment_file" {
    defaults = {
      id = "local:snippets/user-data.yaml"
    }
  }
}

variables {
  proxmox_endpoint     = "https://pve.test:8006/"
  proxmox_api_token    = "root@pam!test=00000000-0000-0000-0000-000000000000"
  proxmox_node         = "pve"
  ubuntu_image_file_id = "local:iso/ubuntu.img"
  gateway              = "192.0.2.1"
  vm_password          = "secret"
  vm_id_start          = 9101
  vms = {
    "kube-cp01" = { ip = "192.0.2.11", role = "control_plane" }
    "kube-wl01" = { ip = "192.0.2.21", role = "worker" }
  }
}

run "new_cluster" {
  assert {
    condition     = { for name, vm in proxmox_virtual_environment_vm.vm : name => vm.vm_id } == { "kube-cp01" = 9101, "kube-wl01" = 9102 }
    error_message = "The VMs of a new cluster get consecutive IDs in name order."
  }
}

run "add_a_vm_in_the_middle" {
  variables {
    vms = {
      "kube-cp01" = { ip = "192.0.2.11", role = "control_plane" }
      "kube-cp02" = { ip = "192.0.2.12", role = "control_plane" }
      "kube-wl01" = { ip = "192.0.2.21", role = "worker" }
    }
    vm_ids = { "kube-cp02" = 9110 }
  }

  assert {
    condition     = proxmox_virtual_environment_vm.vm["kube-wl01"].vm_id == 9102
    error_message = "An existing VM must keep its ID."
  }

  assert {
    condition     = proxmox_virtual_environment_vm.vm["kube-cp02"].vm_id == 9110
    error_message = "A new VM gets its ID from vm_ids."
  }
}

run "remove_the_first_vm" {
  variables {
    vms = {
      "kube-cp02" = { ip = "192.0.2.12", role = "control_plane" }
      "kube-wl01" = { ip = "192.0.2.21", role = "worker" }
    }
  }

  assert {
    condition     = { for name, vm in proxmox_virtual_environment_vm.vm : name => vm.vm_id } == { "kube-cp02" = 9110, "kube-wl01" = 9102 }
    error_message = "The remaining VMs must keep their IDs."
  }
}

run "duplicate_ids_are_refused" {
  command = plan

  variables {
    vm_ids = { "kube-cp01" = 9110, "kube-wl01" = 9110 }
  }

  expect_failures = [var.vm_ids]
}
