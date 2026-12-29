# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.15.3] - 2026-12-29

### Changed

- Pin the Proxmox provider to [0.127.0](https://github.com/bpg/terraform-provider-proxmox/releases/tag/v0.127.0)
  and refresh its lock file.
- Use [ansible-role-kubernetes v3.10.1](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.10.1)
  on all six platforms. This updates the Argo CD, Headlamp, kube-prometheus-stack
  and Traefik charts. The Kubernetes and Cilium defaults stay unchanged.

## [0.15.2] - 2026-12-23

### Fixed

- Re-run the Ansible playbook when an offline archive is rebuilt at the same
  path. The first offline apply after this update records the archive checksum
  and runs the playbook once. No VMs are replaced by this change.

## [0.15.1] - 2026-12-23

### Changed

- Pin [Ansible role v3.10.0](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.10.0),
  which updates Longhorn to 1.13.1, metrics-server to 0.9.2, cert-manager to 1.22.0,
  and the kube-prometheus-stack, Traefik and Velero charts. Kubernetes and Cilium stay
  the same. See [UPGRADING.md](UPGRADING.md) if you use cert-manager or Longhorn.

## [0.15.0] - 2026-12-23

### Added

- Proxmox: `vm_ids` sets the ID of single VMs, for a new VM whose counted ID is taken.

### Fixed

- **Proxmox: adding or removing a VM no longer replaces other VMs.** The IDs are
  counted in name order, so a new `kube-cp04` shifted every worker's ID, and the
  provider destroys and recreates a VM whose ID changes. Existing VMs now keep theirs.
- Offline: a rebuilt `offline_bundle` is unpacked on existing nodes. It was skipped
  when any bundle was there, so an offline upgrade never got its packages and images.
  `upgrade.yml` imports the new images on every node before it upgrades the first.
- VirtualBox and Workstation: when creating a VM fails halfway, the unfinished VM is
  removed. Before, every later `apply` stopped because it already existed.
- VirtualBox on Windows: `create` no longer fails on VBoxManage's message that the VM
  does not exist yet.
- VirtualBox: a downloaded image that is damaged or from another `ubuntu_ova` URL is
  downloaded again, and a bad download is not kept.
- `kubernetes_registry_image` in `ansible_extra_vars` reaches the offline bundle build.

### Changed

- Pin [Ansible role v3.9.9](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.9.9),
  which fixes offline upgrades, node removal while the API server is down, and new
  controllers in a cluster on an older release. Kubernetes and Cilium stay the same.

## [0.14.3] - 2026-12-19

### Changed

- Pin [Ansible role v3.9.8](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.9.8)
  for Kubernetes 1.36.8 and Cilium 1.20.6 across all six platforms.
- Upgrade the Proxmox provider from 0.125.1 to 0.126.0 and refresh its
  OpenTofu lock file. See [UPGRADING.md](UPGRADING.md) for compatibility.
- Update the CodeQL SARIF uploader to 4.39.7.

## [0.14.2] - 2026-12-16

### Security

- Update the default Ansible role from v3.9.4 to
  [v3.9.7](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.9.7)
  across all six platforms. This brings upstream security fixes to the
  optional Traefik, Argo CD and kube-prometheus-stack installations.
  Kubernetes and Cilium stay at 1.36.7 and 1.20.5.

## [0.14.1] - 2026-12-15

### Fixed

- Continue starting Workstation clones when no expandable disk is found.
  Disk discovery now warns as intended instead of exiting under pipefail.

## [0.14.0] - 2026-12-15

### Changed

- SSH now defaults to key-only login when public keys are supplied.
  Set `ssh_password_auth = true` to keep password login. Review the plan
  before applying. Changed user data can replace Workstation and VirtualBox
  VMs. See [UPGRADING.md](UPGRADING.md) for migration steps.

### Fixed

- Check cloud-init status before continuing with Ansible provisioning.

## [0.13.1] - 2026-12-12

### Fixed
- Default `ansible_role_version` is `v3.9.4`: the role pulls the control-plane
  images with retries before `kubeadm init` and the control-plane
  `kubeadm join`. The nightly end-to-end test failed when registry.k8s.io
  answered 429 Too Many Requests during `kubeadm init`.

## [0.13.0] - 2026-12-10

### Changed
- OpenTofu (`tofu`, 1.13) is the default tool: the README, `UPGRADING.md`,
  the output and variable descriptions, the offline kit and the end-to-end
  tests use it. Terraform still works and CI still validates and tests every
  platform and module with both, and runs the Workstation test with both.
- `versions.tf` pins every provider to an exact version (the ones locked
  before: bpg/proxmox 0.125.1, vmware/vsphere 2.18.0, josenk/esxi 1.10.3,
  dmacvicar/libvirt 0.9.9, hashicorp/local 2.9.1, hashicorp/http 3.6.3), so
  OpenTofu and Terraform install the same versions; before, OpenTofu took the
  newest ones the constraints allowed. The `.terraform.lock.hcl` files hold the
  OpenTofu (`registry.opentofu.org`) checksums. The provider lock workflow
  locks with OpenTofu, checks them with `tofu init -lockfile=readonly` and
  checks that Terraform initializes with the same versions. Dependabot uses
  its `opentofu` ecosystem for provider updates. Every checksum matches the
  provider's GitHub release; with OpenTofu, `hashicorp/local` and
  `hashicorp/http` are OpenTofu's own builds (`opentofu/terraform-provider-*`,
  signed with OpenTofu's key), not HashiCorp's release binaries.
- Offline kit: `scripts/prepare-offline.sh` bundles OpenTofu from its GitHub
  release (checked against `tofu_<version>_SHA256SUMS`; `TOFU_VERSION`, default
  the local `tofu`) and builds the providers mirror and the bundle variables
  with `tofu`. `KIT_TOOL=terraform` bundles Terraform as before. `install.sh`
  and `install.ps1` install whichever the kit has. The offline-kit workflow
  tests an OpenTofu kit on every distribution and Windows, and a Terraform kit
  on Debian.
- End-to-end tests run with OpenTofu. The `upgrade` scenario deploys the
  previous release with Terraform and upgrades it with OpenTofu on the same
  state (the migration in `UPGRADING.md`).
- `UPGRADING.md`: run `init` without `-upgrade` on every upgrade, so the
  committed lock files set the provider versions.

### Security
- HashiCorp's CI breach (HCSEC-2026-64, 2026-12-05), in which release-signing
  credentials may have been stolen: CI installs the exact Terraform CLI 1.17.3
  (released 2026-12-02) instead of the latest one, so the offline kit built in
  CI bundles that version too. Dependabot proposes no `hashicorp/*` updates
  (the `hashicorp/local` and `hashicorp/http` providers and the
  `hashicorp/setup-terraform` action) until HashiCorp confirms the rotation.
  The committed `.terraform.lock.hcl` files already pin every provider by hash
  to a version locked before the breach; do not run `init -upgrade` until
  then.
- The provider lock workflow no longer runs `terraform init -upgrade`: it kept
  every provider at the newest version its constraint allowed, on every branch
  that changed a `versions.tf`. Providers now stay at their locked versions and
  only get the missing checksums.

### Fixed
- End-to-end test: the host preparation adds the Ubuntu archive to apt when the
  runner has none configured (a GitHub-hosted runner came up with only
  packages.microsoft.com, so QEMU and libvirt could not be installed).

## [0.12.5] - 2026-12-08

### Changed
- Default `ansible_role_version` is `v3.9.3`: Traefik chart 43.1.0 (with its
  CRD update), kube-prometheus-stack 94.5.0 and Helm v3.22.2.
- CI: filelock 4.3.0 in the pre-commit requirements.

## [0.12.4] - 2026-12-03

### Changed
- Default `ansible_role_version` is `v3.9.2`: kube-prometheus-stack 94.4.1,
  Argo CD chart 10.20.4.
- CI: sigstore/cosign-installer 4.1.4, github/codeql-action/upload-sarif 4.39.5,
  ansible-core 2.21.7 on Python 3.12 (2.22.1 needs Python 3.13). The lock file
  `.github/requirements/ansible.txt` is generated with
  `uv pip compile --universal --generate-hashes --no-header --no-annotate
  --python-version 3.12`, so it keeps the Python 3.12 entries that Dependabot
  dropped.

## [0.12.3] - 2026-12-03

### Changed
- Default `ansible_role_version` is `v3.9.1`: Kubernetes 1.36.5 -> 1.36.7.

## [0.12.2] - 2026-12-03

### Changed
- Default `ansible_role_version` is `v3.9.0`: Traefik chart 43.0.0 (Traefik
  Proxy v3.8; the role now also upgrades the chart's CRDs), kube-prometheus-stack
  94.2.2, Argo CD chart 10.20.2 and velero-plugin-for-aws v1.14.5.
- Provider bpg/proxmox 0.123.0 -> 0.123.1.
- CI: github/codeql-action/upload-sarif 4.39.4, moto 5.2.6 for the E2E tests.
  Dependabot skips ossf/scorecard-action 2.6.0, whose published image is
  missing from ghcr.io; the Scorecard workflow stays on v2.5.0.

## [0.12.1] - 2026-11-24

### Changed
- Default `ansible_role_version` is `v3.8.0`: Argo CD chart 10.18.2,
  kube-prometheus-stack 93.9.0 (the Velero AWS plugin stays on v1.14.x, which
  matches the Velero 1.18 the pinned chart deploys), and
  `kubernetes_addons_extra_values` for more Helm values per add-on, such as a
  registry mirror.
- The offline kit passes `kubernetes_addons_extra_values` to the bundle build,
  so the bundle stages the images those values name.
- The end-to-end tests pull Argo CD's Redis from `mirror.gcr.io`:
  `ecr-public.aws.com` rate-limits anonymous pulls from shared CI runners
  (`429 Data limit exceeded`), which failed the nightly test.

### Fixed
- CHANGELOG: the CI hardening and the proxmox provider update were listed as
  unreleased, but shipped in 0.12.0.

## [0.12.0] - 2026-11-21

### Added
- `docs/troubleshooting-libvirt-ubuntu.md`: troubleshooting guide for the
  libvirt platform on Ubuntu hosts (daemon/socket setup, libvirt group,
  storage pool, file permissions/ACL, AppArmor and stale state after failed
  applies), from a full deploy- diagnose- fix cycle on Ubuntu 26.04.
- `LICENSE`: MIT.

### Changed
- CI hardening for OpenSSF Scorecard: every GitHub Action is pinned to a
  commit SHA (the SLSA generator stays on its tag, as it requires), `pip`
  installs ansible-core, pre-commit and the E2E moto server from hash-pinned requirements in
  `.github/requirements/` (kept up to date by Dependabot), and the workflows
  that write (`track-ansible-role.yml`, `providers-lock.yml`) grant write
  permissions per job instead of to the whole workflow.
- Provider bpg/proxmox 0.122.0 -> 0.123.0.

## [0.11.0] - 2026-11-18

### Added
- Signed releases: every new release gets a source archive, `SHA256SUMS`,
  Sigstore signatures (`*.sigstore.json`) and SLSA build provenance
  (`*.intoto.jsonl`), made by the new `sign-release.yml` workflow. How to
  verify them is in the new `SECURITY.md`, which also says how to report a
  vulnerability. Releases 0.6.1 to 0.10.0 were signed afterwards.
- OpenSSF Scorecard workflow and README badge.

### Changed
- Default `ansible_role_version` v3.4.1 -> v3.6.0
  ([3.5.0](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.5.0),
  [3.6.0](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.6.0)):
  downloads are retried, newer Cilium, Cilium CLI, metrics-server, Velero,
  Argo CD, Traefik and kube-prometheus-stack (93.x, with its CRDs upgraded by
  the chart's upgrade job).
- Providers: bpg/proxmox 0.120.0 -> 0.122.0, vmware/vsphere 2.17.2 -> 2.18.0.

### Fixed
- The pull requests of the role tracking workflow got no checks, because
  GitHub starts no workflows for pull requests made with `GITHUB_TOKEN`. The
  workflow now starts the Release and end-to-end workflows on its branch.
- End-to-end tests: the nightly `basic` run failed when github.com answered
  504 for the libvirt provider's checksums, for more than an hour. The
  providers are now kept in a cache between runs, and `terraform init` is
  retried up to four times.

## [0.10.0] - 2026-11-06

### Added
- `scripts/prepare-offline.sh -f terraform.tfvars`: the bundle gets the
  add-ons and versions of the cluster's settings (`ansible_extra_vars`,
  `velero`), read through the new `modules/role-vars`, the module that also
  writes the inventory. The result is kept in the kit as
  `kubernetes-offline.vars.json`.
- End-to-end scenarios on libvirt besides the nightly `basic` one, weekly and
  by hand: `addons` (Argo CD, Traefik, cert-manager, and Velero with a backup
  to an S3 server on the runner), `offline` (no route out, installed from a kit built with `-f`)
  and `upgrade` (previous release, then this commit; no VM may be replaced).
- CI runs the Workstation platform end to end with fake `vmrun`,
  `vmware-vdiskmanager` and `ovftool` (`tests/workstation/run.sh`).

### Changed
- The `terraform.tfvars.example` files are generated from
  `shared/terraform.tfvars.example.tmpl` from the Login section on, like the
  shared `.tf` files. They show how to turn Argo CD off, and the offline kit.

### Fixed
- Offline installs: Hubble UI stayed Pending because its images were pinned by
  digest (default `ansible_role_version` is now `v3.4.1`, which renders them
  tag-only). Found by the new `offline` end-to-end scenario.
- Offline installs with the default settings failed since 0.9.0: Terraform
  turned Argo CD on, but the kit built the bundle with the role's defaults
  (Argo CD off), so its chart and images were missing. The bundle now always
  has the template defaults, and with `-f` the cluster's own settings.
- The README still said that every add-on is off by default.
- The role tracking workflow also updates the shared tfvars example.

## [0.9.0] - 2026-11-06

### Changed
- Argo CD is installed by default (`kubernetes_argocd_enabled = true`, role
  add-on since v3.2.0). Turn it off with
  `ansible_extra_vars = { kubernetes_argocd_enabled = false }`. See
  [UPGRADING.md](UPGRADING.md).

## [0.8.0] - 2026-11-05

### Added
- Nightly end-to-end test on libvirt: a real cluster (one controller, one
  worker) is deployed on a KVM-enabled GitHub runner with `run_ansible`, and
  both nodes must become Ready.
- CI validates every platform and runs the module tests with OpenTofu as well
  as Terraform.
- `UPGRADING.md`: what each version changes for existing deployments, based
  on the rendered cloud-init of every release (VirtualBox and Workstation VMs
  are replaced when upgrading across 0.2.0, 0.3.3 and 0.6.0).
- `scripts/prepare-offline.sh` builds the Kubernetes bundle
  (`kubernetes-offline.tar`) without a cluster, with the role's
  `offline_build` in an Ubuntu 26.04 container (docker or podman); `-e` passes
  the add-on switches for the build, `-K` skips it. One command now collects
  everything for an offline deployment. The Ubuntu image is chosen from the
  platforms (`-i auto`: `.img` for Proxmox/libvirt, OVA otherwise).
- The offline kit installs on the offline Terraform/Ansible machine with
  `install.sh` on Debian, Ubuntu, RHEL, Rocky Linux, AlmaLinux and Fedora:
  Terraform binaries for every `-a` target, Ansible on a portable CPython
  (python-build-standalone) instead of wheels for the build machine's
  Python, and git, sshpass, xorriso and the OpenSSH client as local apt/dnf
  repositories for the current releases (Debian 13, Ubuntu 26.04,
  RHEL/Rocky/AlmaLinux 10, Fedora; `-d` changes the list). `install.ps1`
  sets up Terraform on Windows (Ansible does not run there). A weekly CI job
  installs a kit without network access on Debian 13, Ubuntu 26.04,
  AlmaLinux 10, Rocky Linux 10, RHEL 10 (UBI) and Fedora, and on Windows.
- Workstation: `ubuntu_ova` (with `ubuntu_image_sha256` and
  `template_network`) creates `template_vmx` with ovftool when it does not
  exist yet.
- `velero` variable for the Velero backup add-on of ansible-role-kubernetes
  (v3.3.0+): backups of all namespaces and volume data to S3/MinIO. Off by
  default.

### Changed
- The common variables, `common.tf` and `ansible.tf` (now with the Ansible
  outputs) are generated from `shared/` by `scripts/sync-common.sh`, instead of
  being kept in sync by hand; `--check` runs in pre-commit and CI. Resources
  and the rendered cloud-init are unchanged.
- Default `ansible_role_version` is `v3.4.0` (Velero add-on, offline bundle
  without a cluster, Renovate).

### Fixed
- **libvirt: the VMs did not boot.** The domain had no ACPI, so libvirt
  started QEMU with `acpi=off` and Ubuntu never came up on the q35 machine.
  ACPI and APIC are now enabled. The base image is readable for QEMU
  (`0644`) and is named as the backing store of each VM disk. Found by the
  new E2E test, which now deploys a two-node cluster on libvirt.
- libvirt README: the AppArmor `Permission denied` fix on Ubuntu/Debian
  hosts (`security_driver = "none"`).
- `prepare-offline.sh` failed in a fresh clone ("Module not installed")
  before mirroring the providers.
- The role tracking workflow did not update `shared/`, so its pull requests
  would fail the sync check.

## [0.7.0] - 2026-11-04

### Added
- The admin kubeconfig is fetched after `run_ansible` (`kubeconfig` output).
- Cluster operations with ansible-role-kubernetes:
  - `remove_nodes` drains and removes nodes from the cluster before their VMs
    are deleted; adding a VM to `vms` joins a new node.
  - `kubernetes_upgrade` runs the rolling upgrade when the role version or
    `ansible_extra_vars` change.
  - `etcd_backup_command` output fetches the newest etcd backups.
- Networking: per-VM `ipv6` (with `ipv6_prefix_length`, `ipv6_gateway`) and
  `secondary_ip` for a second NIC on every platform, with fixed MAC addresses
  so the guest can tell the NICs apart. Proxmox gets `secondary_vlan_id`.
- Ubuntu image verification: Proxmox verifies the download against
  `SHA256SUMS` (or `ubuntu_image_sha256`), VirtualBox verifies the OVA, and
  libvirt and ESXi check a local file against `ubuntu_image_sha256`.
- `scripts/prepare-offline.sh` collects the providers, Ansible, the role and
  the verified Ubuntu images for an offline install.
- `terraform test` for `modules/cloud-init` and `modules/ansible`, tflint,
  Trivy, shellcheck and a check that the common variables match, run by CI
  and by the new pre-commit configuration.
- Committed provider lock files, a workflow that regenerates them, and
  Dependabot updates for the Terraform providers.

### Changed
- Default `ansible_role_version` is `v3.2.0`, which adds optional Traefik,
  cert-manager and Argo CD (enable them with `ansible_extra_vars`).
- Proxmox needs the `hashicorp/http` provider (for `SHA256SUMS`). With
  verification on, the image download gets a checksum, which replaces the
  downloaded image once on existing deployments (the VMs are not affected).

## [0.6.1] - 2026-11-04

### Changed
- Default `ansible_role_version` is `v3.1.1`, which fixes registry pushes and
  verification failing (HTTP 500 or stale 404) on the shared registry volume.

## [0.6.0] - 2026-11-02

### Added
- Offline (air-gapped) deployment on all platforms, using the offline mode of
  ansible-role-kubernetes:
  - `stage_offline_bundle` stages a bundle on an online cluster
    (`--tags offline_stage`) and fetches it from the first controller to
    `offline_bundle` with the new `ansible/fetch-offline-bundle.yml`.
  - `offline = true` installs from that bundle: cloud-init skips package
    installs and disables the Ubuntu archive sources, `ansible/site.yml`
    unpacks the bundle to `/opt/kubernetes-offline` on every node, and the
    role runs with `kubernetes_offline_mode`.
- `apt_mirror` and `apt_security_mirror` point the VMs at an internal Ubuntu
  mirror, and `ntp_servers` sets the time servers.
- Proxmox: `ubuntu_image_file_id` uses a cloud image already on the node
  instead of downloading `ubuntu_image_url`.
- README guide for offline deployment: provider mirror, local role copy,
  images, staging and installing.
- CI also syntax-checks `ansible/fetch-offline-bundle.yml`.

## [0.5.0] - 2026-11-02

### Added
- `virtualbox/`: the 6 Ubuntu 26.04 VMs on VirtualBox (Windows, macOS and
  Linux hosts). Terraform runs `VBoxManage` through `scripts/vm.sh` or
  `scripts/vm.ps1`: it imports the Ubuntu cloud image OVA (downloaded once),
  sets CPU, memory and disk size, attaches a cloud-init NoCloud seed ISO with
  the user, password, SSH and static IP, and starts the VMs. Bridged, NAT
  network and host-only networking are supported. Inventory generation and
  `run_ansible` work as on the other platforms.

## [0.4.0] - 2026-11-01

### Added
- `libvirt/`: the 6 Ubuntu 26.04 VMs on KVM/QEMU with the `dmacvicar/libvirt`
  provider (0.9.x). The cloud image is downloaded into a storage pool once and
  each VM gets a copy-on-write disk and a cloud-init NoCloud ISO with the
  user, password, SSH and static IP. VMs attach to a libvirt network or a host
  bridge. Inventory generation and `run_ansible` work as on the other platforms.

## [0.3.3] - 2026-10-31

### Changed
- Default `ansible_role_version` is `v3.1.0`, which can turn off Longhorn and
  the internal registry on small hosts and fixes the bootstrap order.

### Fixed
- Proxmox VMs reboot once on first boot when cloud-init lost the interface
  rename race and the static address is missing.
- `.gitignore` covers saved plan files (`tfplan*`), which contain secrets.

## [0.3.2] - 2026-10-30

### Changed
- README shows badges for the Release and Track ansible-role-kubernetes
  workflows, the latest release and the latest ansible-role-kubernetes release.

## [0.3.1] - 2026-10-30

### Changed
- CI uses `actions/checkout` v7, `actions/setup-python` v7 and
  `hashicorp/setup-terraform` v4, which run on Node.js 24 instead of the
  deprecated Node.js 20.
- Dependabot keeps the GitHub Actions versions up to date.

## [0.3.0] - 2026-10-30

### Added
- `ansible_host` per VM in `vms`: Ansible connects to that address and the VM's
  `ip` is passed to the role as `kubernetes_node_ip`.
- Validation that VM names are valid hostnames/Kubernetes node names and that
  every VM has a unique IP address.
- `track-ansible-role` workflow that checks daily for new
  ansible-role-kubernetes releases and opens a pull request that updates
  `ansible_role_version`.

### Changed
- Default `ansible_role_version` is `v3.0.0`, which takes node names and
  addresses from the inventory. With `run_ansible = true`, the next apply runs
  the new role version; read its
  [upgrade notes](https://github.com/636B65/ansible-role-kubernetes/releases/tag/v3.0.0)
  first for existing clusters.

## [0.2.0] - 2026-10-30

### Added
- Integration with [ansible-role-kubernetes](https://github.com/636B65/ansible-role-kubernetes):
  every platform generates `.ansible/inventory.yml` with the `k8s_control_plane`
  and `k8s_workers` groups and the role variables.
- `run_ansible` option that installs the role (pinned with `ansible_role_version`,
  default `v2.0.0`) and runs `ansible/site.yml` after the VMs are created.
- New variables: `ansible_ssh_private_key_file`, `ansible_role_source`,
  `ansible_role_version`, `kubernetes_api_vip`, `kubernetes_keepalived_auth_pass`,
  `ansible_extra_vars` and `ansible_playbook_args`.
- `role` (`control_plane` or `worker`) per VM in `vms`.

### Changed
- Default VMs are now `kube-cp01..03` (control plane) and `kube-wl01..03`
  (workers). Existing deployments with the old default names are replaced;
  set `vms` explicitly to keep them.
- Default `disk_gb` is 60 and `extra_packages` defaults to `open-iscsi` and
  `nfs-common`, as required by Longhorn in ansible-role-kubernetes.
- The templates now also need the `hashicorp/local` provider.

## [0.1.0] - 2026-10-30

### Added
- Terraform templates that create 6 Ubuntu 26.04 VMs on Proxmox (`bpg/proxmox`),
  vCenter (`vmware/vsphere`), standalone ESXi (`josenk/esxi`) and
  VMware Workstation (`vmrun` scripts for Linux and Windows).
- Shared cloud-init module for static IP, user/password, SSH and
  CPU/memory/disk, globally or per VM.
- CI workflow that validates Terraform and creates a tag and GitHub release
  from `VERSION`.
