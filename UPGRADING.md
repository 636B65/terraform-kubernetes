# Upgrading

How to move an existing deployment to a newer version of these templates.
The [CHANGELOG](CHANGELOG.md) lists every change; this guide covers what can
affect VMs and clusters that already exist.

## Every upgrade

1. Read the sections below for every version between yours and the target.
2. Pull the new version and run `tofu init` (or `terraform init`) in your
   platform directory. Without `-upgrade`: the committed `.terraform.lock.hcl`
   sets the provider versions of the release.
3. **Run `tofu plan` and read it before `apply`.** Look for
   `must be replaced` and `destroy` on VMs (`terraform_data.vm`,
   `*_virtual_machine`, `*_vm`, `libvirt_domain`, `esxi_guest`). A replaced VM
   is a new, empty machine.
4. With `run_ansible = true`, a new default `ansible_role_version` runs the
   playbook again on `apply`. Read the role's
   [upgrade notes](https://github.com/636B65/ansible-role-kubernetes/blob/main/CHANGELOG.md)
   for the versions in between. Kubernetes itself is only upgraded by the
   rolling upgrade (`kubernetes_upgrade = true`, see the README).

### When VMs are replaced

The guest only reads cloud-init on its first boot. On **VirtualBox** and
**VMware Workstation** a VM is replaced (destroyed and created again) when its
rendered cloud-init changes, so a changed template replaces every VM there.
On Proxmox, vCenter, ESXi and libvirt the new cloud-init data is stored but
the running VMs keep their configuration.

The rendered cloud-init changed in **0.2.0**, **0.3.3** and **0.6.0** (and
changes whenever you change a setting in it, such as `extra_packages`). On
VirtualBox and Workstation, upgrading across one of these versions replaces
the VMs. To keep a cluster there, stay on the version you have, or rebuild it
deliberately: back up what you need (`etcd_backup_command`, your workloads),
apply, and run the playbook on the new VMs.

### Moving to key-only SSH

New VM configurations with `ssh_public_keys` now default to key-only login.
If you rely on password login as well, set `ssh_password_auth = true` before
planning to retain the previous configuration. Otherwise check that Ansible
can find the private key (or set `ansible_ssh_private_key_file`) and review the
plan: the user-data change can replace existing Workstation and VirtualBox VMs.
For guests that are not recreated, update SSH settings on the guest separately.
Rotate previously stored passwords and handle old state backups securely.

## 0.15.2 → 0.15.3

- Proxmox provider 0.127.0 replaces a managed file when its source file
  changes. Check the plan for file replacements and disk changes before applying.
- The new default role updates four add-on charts. Rebuild offline kits
  before using the new role.

## 0.15.0 → 0.15.1

- No VM is replaced. With `run_ansible = true`, `apply` runs the playbook again and
  updates the installed components, Longhorn included. Check that every Longhorn
  volume is healthy first.
- Read the [role release notes](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.10.0)
  if you use cert-manager or Longhorn V2 volumes.
- Offline: build the kit again.

## 0.14.3 → 0.15.0

- The rendered cloud-init and the inventory are unchanged, and no VM is replaced.
- **Proxmox:** upgrade before you add or remove a VM. Older versions replace the VMs
  that come after it in name order. Existing VMs keep their ID from now on; if a new
  VM's counted ID is taken, give it another one in `vm_ids`. After a deployment has
  had VMs added or removed, set `vm_ids` for a VM you recreate as well.
- With `run_ansible = true`, `apply` runs the playbook again (new role version
  v3.9.9 and a changed `site.yml`). It does not change a cluster that is up to date.
- Offline: build the kit again. The first run unpacks the bundle on every node once
  more, because older versions did not record which bundle a node has.

## 0.14.2 → 0.14.3

The role default moves to v3.9.8. Update any explicit role pin in your
tfvars to use it. Follow the rolling upgrade procedure for existing clusters.
Rebuild offline kits before upgrading.

[Proxmox provider 0.126.0](https://github.com/bpg/terraform-provider-proxmox/releases/tag/v0.126.0)
changes the node firewall and cluster options resources. These templates
do not manage those resources. Review any local extensions using them
before applying. The VM definitions and cloud-init templates are unchanged.

## 0.14.1 → 0.14.2

The default Ansible role is now v3.9.7. If your tfvars explicitly pin
`ansible_role_version`, update that value to pick up the new charts.
Review the [role release notes](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.9.7)
before applying, especially for customized Grafana sidecars and Argo CD
charts with external schema references. Rebuild offline bundles that include
Traefik or Argo CD. This change does not enable any additional add-ons.

## 0.13.0 → 0.13.1

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.9.4)
  runs the playbook again on `apply`; on an existing cluster it changes
  nothing (the image pulls only run for nodes that are not initialized yet).

## 0.12.x → 0.13.0

- No change to resources, the rendered cloud-init or the inventory. The
  default `ansible_role_version` stays v3.9.3.
- OpenTofu (`tofu`, 1.13) is the default tool of the documentation, the
  offline kit and the tests. Terraform keeps working: `versions.tf` pins every
  provider to the exact version locked before (bpg/proxmox 0.125.1,
  vmware/vsphere 2.18.0, josenk/esxi 1.10.3, dmacvicar/libvirt 0.9.9,
  hashicorp/local 2.9.1, hashicorp/http 3.6.3), so both tools install the
  same ones. The lock files hold the OpenTofu checksums; `terraform init`
  replaces them with Terraform's in your working copy. Do not commit that,
  and restore the file (`git checkout -- .terraform.lock.hcl`) before you
  pull a new version.
- **Moving a deployment from Terraform to OpenTofu** works on the same state
  (tested by the `upgrade` end-to-end scenario: the previous release deployed
  with Terraform 1.17, this one applied with OpenTofu 1.13):
  1. Back up the state (`terraform.tfstate` or your backend's) and make sure
     `terraform plan` shows no changes.
  2. [Install OpenTofu](https://opentofu.org/docs/intro/install/) 1.13.
  3. In the platform directory: `tofu init`, then `tofu plan`. It must show
     no changes (OpenTofu reads the Terraform state and maps the providers to
     `registry.opentofu.org`).
  4. `tofu apply` writes the state with OpenTofu. From then on use `tofu`
     only; to go back to Terraform, restore the backup from step 1.
- Offline: build the kit again (`scripts/prepare-offline.sh`). It bundles
  OpenTofu now, from its GitHub release; set `KIT_TOOL=terraform` to bundle
  Terraform as before. `install.sh` and `install.ps1` install whichever the
  kit has.

## 0.12.4 → 0.12.5

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.9.3)
  runs the playbook again on `apply` and updates Helm on the controllers and,
  if enabled, Traefik and kube-prometheus-stack to their new pinned charts.
- Offline: build the kit again, so the bundle has the new versions.

## 0.12.3 → 0.12.4

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.9.2)
  runs the playbook again on `apply` and updates Argo CD and, if enabled,
  kube-prometheus-stack to their new pinned charts.
- Offline: build the kit again, so the bundle has the new versions.

## 0.12.2 → 0.12.3

- No change to resources, the rendered cloud-init or the inventory.
- New clusters get Kubernetes 1.36.7. An existing cluster keeps its version
  until you run the role's rolling upgrade (`upgrade.yml`) with
  `ansible_role_version = "v3.9.1"`.
- Offline: build the kit again, so the bundle has the new packages and images.

## 0.12.1 → 0.12.2

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.9.0)
  runs the playbook again on `apply` and updates Argo CD and, if enabled,
  Traefik (chart 43, Traefik Proxy v3.8) and kube-prometheus-stack (chart 94)
  to their new pinned charts. With Traefik's Gateway API provider, move
  `TCPRoute` objects to `gateway.networking.k8s.io/v1` first.
- Offline: build the kit again, so the bundle has the new versions.

## 0.12.0 → 0.12.1

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.8.0)
  runs the playbook again on `apply` and updates Argo CD and, if enabled,
  kube-prometheus-stack to their new pinned charts.
- Offline: build the kit again, so the bundle has the new versions.

## 0.10.x → 0.11.0

- No change to resources, the rendered cloud-init or the inventory.
- With `run_ansible = true`, the new default `ansible_role_version` (v3.6.0)
  runs the playbook again on `apply` and updates the add-ons you enabled to
  their new pinned versions. kube-prometheus-stack moves to chart 93.x; the
  role updates its CRDs with the chart's upgrade job, so no manual step is
  needed.
- `terraform init -upgrade` picks up the newer proxmox and vsphere providers.
- Offline: build the kit again, so the bundle has the new versions.

## 0.9.x → 0.10.0

- No change to resources, the rendered cloud-init or the inventory.
- Offline: build the kit again with `scripts/prepare-offline.sh -f
  terraform.tfvars`, so the bundle has Argo CD (default since 0.9.0) and the
  other add-ons you enabled.

## 0.8.x → 0.9.0

No VM is replaced. With `run_ansible = true` the next `apply` runs the
playbook again and installs Argo CD (namespace `argocd`, ClusterIP service) on
the existing cluster. To keep a cluster without it, set
`ansible_extra_vars = { kubernetes_argocd_enabled = false }` before applying.
Turning it off later does not uninstall it. With `offline = true`, stage the
bundle again so it contains the Argo CD chart and images.

## 0.7.x → 0.8.0

- No change to the rendered cloud-init.
- Default `ansible_role_version` `v3.4.0`: with `run_ansible = true` the
  playbook runs again on `apply`. Velero and the other add-ons stay off
  unless you turn them on (`velero`, `ansible_extra_vars`).
- **libvirt:** the domains get ACPI/APIC and a disk backing store, and the
  base image volume gets a mode: Terraform replaces the libvirt VMs (and the
  base volume). VMs from earlier versions never booted (see the
  CHANGELOG), so there is nothing to keep.
- Workstation: `terraform_data.template` is only created when you set
  `ubuntu_ova`, and only creates `template_vmx` if it does not exist yet.
- Offline kit: the layout changed. Build a new kit with
  `scripts/prepare-offline.sh` and install it with `install.sh` /
  `install.ps1` instead of the old manual steps (`python/` wheels and the
  hand-edited `terraformrc` are gone).
- Contributors: the common variables, `common.tf` and `ansible.tf` are
  generated from `shared/` (`scripts/sync-common.sh`); edit them there.

## 0.6.x → 0.7.0

- **Lock files are committed.** If you have a local
  `<platform>/.terraform.lock.hcl` that git does not track, `git pull` refuses
  to overwrite it: delete it, pull, and run `terraform init`.
- **Proxmox** needs the `hashicorp/http` provider, and the image download is
  now verified against `SHA256SUMS`. Adding the checksum can replace the
  download resource once (the image is downloaded again); the VMs are not
  affected because their disk ignores later image changes. Set
  `verify_ubuntu_image = false` to opt out.
- Default `ansible_role_version` `v3.2.0` (optional add-ons, off by default).
- IPv6 and a second NIC apply to new VMs only (first boot).

## 0.5.x → 0.6.0

- **Rendered cloud-init changed: VirtualBox and Workstation VMs are
  replaced** (see above).
- Proxmox: the image download resource got `count`; a `moved` block keeps the
  existing image, so nothing is downloaded again.

## 0.3.x → 0.4.0 / 0.5.0

- New platforms only (libvirt, VirtualBox). Nothing changes for existing ones.

## 0.3.2 → 0.3.3

- **Rendered cloud-init changed (`power_state` reboot): Workstation VMs are
  replaced.**
- Default `ansible_role_version` `v3.1.0`.

## 0.2.x → 0.3.0

- Default `ansible_role_version` `v3.0.0`, which takes node names and
  addresses from the inventory and can rename machines on the next run; read
  its upgrade notes first.
- VM names must now be lowercase letters, digits and hyphens, and IPs must be
  unique (`plan` fails otherwise).

## 0.1.x → 0.2.0

- **The default `vms` changed** from `ubuntu-01..06` to `kube-cp01..03` and
  `kube-wl01..03`. If you relied on the default, set `vms` explicitly to your
  old names, or every VM is replaced.
- Default `disk_gb` 40 → 60: Proxmox and vCenter grow the disks in place;
  ESXi and Workstation may replace the VMs. Set `disk_gb = 40` to keep them.
- Default `extra_packages` adds `open-iscsi` and `nfs-common`, which changes
  the rendered cloud-init (**Workstation VMs are replaced**); set
  `extra_packages = []` to keep the old value.
- The templates need the `hashicorp/local` provider: run
  `terraform init -upgrade`.
