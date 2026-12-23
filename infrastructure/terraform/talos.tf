locals {
  talos_base_extensions = [
    "siderolabs/qemu-guest-agent",
    "siderolabs/iscsi-tools",
    "siderolabs/util-linux-tools",
  ]
  soci_workers = toset(["worker-pve1", "worker-pve2", "worker-pve3"])
}

resource "talos_image_factory_schematic" "cluster" {
  schematic = yamlencode({
    customization = {
      systemExtensions = {
        officialExtensions = local.talos_base_extensions
      }
    }
  })
}

data "talos_image_factory_urls" "cluster" {
  talos_version = local.bom.talos_configuration_version
  schematic_id  = talos_image_factory_schematic.cluster.id
  platform      = "metal"
  architecture  = "amd64"
}

resource "talos_machine_secrets" "cluster" {
  talos_version = local.bom.talos_configuration_version
}

data "talos_machine_configuration" "node" {
  for_each = local.nodes

  cluster_name       = "homenet"
  cluster_endpoint   = local.network.api_endpoint
  machine_type       = each.value.role
  machine_secrets    = talos_machine_secrets.cluster.machine_secrets
  talos_version      = local.bom.talos_configuration_version
  kubernetes_version = local.bom.kubernetes_version

  config_patches = concat([
    yamlencode({
      machine = merge({
        install = {
          disk  = "/dev/sda"
          image = local.talos_installer_images[each.key]
        }
        # Disable host-interface IPv6 after the staged Cilium IPv4 rollback.
        # Do not disable loopback, Cilium interfaces, or Pod namespaces globally.
        sysctls = merge({
          "net.ipv6.conf.ens18.disable_ipv6" = "1"
          }, contains(local.longhorn_clients, each.key) ? {
          "vm.nr_hugepages" = "1024"
        } : {})
        network = {
          nameservers = [local.network.gateway]
          interfaces = [
            merge(
              {
                interface = "ens18"
                addresses = ["${each.value.address}/24"]
                mtu       = local.network.mtu
                routes = [{
                  network = "0.0.0.0/0"
                  gateway = local.network.gateway
                }]
              },
              each.value.role == "controlplane" ? {
                vip = {
                  ip = local.network.api_vip
                }
              } : {}
            )
          ]
        }
        kubelet = merge({
          nodeIP = {
            # Keep node identity independent of ISP IPv6 renumbering.
            validSubnets = [local.network.node_subnet]
          }
          extraArgs = {
            rotate-server-certificates = true
          }
          extraMounts = [{
            destination = "/var/lib/longhorn"
            source      = "/var/lib/longhorn"
            type        = "bind"
            options     = ["bind", "rshared", "rw"]
          }]
          }, contains(local.soci_workers, each.key) ? {
          # The SOCI ImageService proxy receives credentials from imagePullSecrets.
          extraConfig = {
            imageServiceEndpoint = "unix:///var/run/soci-snapshotter/soci-snapshotter-grpc.sock"
          }
          } : {}, each.key == "worker-kata-pve3" ? {
          # Check volumes in use sooner without increasing unchanged status reports.
          extraConfig = {
            nodeStatusUpdateFrequency = "2s"
            nodeStatusReportFrequency = "5m"
          }
        } : {})
        }, contains(local.longhorn_clients, each.key) ? {
        kernel = {
          modules = [
            { name = "nvme_tcp" },
            { name = "vfio_pci" },
            { name = "uio_pci_generic" },
          ]
        }
        } : {}, try(each.value.kata, false) ? {
        nodeLabels = {
          "homelab.wahner.dev/runtime" = "kata"
        }
        nodeTaints = {
          "homelab.wahner.dev/runtime" = "kata:NoSchedule"
        }
        } : {}, each.value.role == "controlplane" ? {
        # tuppr upgrades Talos and Kubernetes through this API. Talos allows
        # the feature only on control-plane nodes; apid proxies to workers.
        features = {
          kubernetesTalosAPIAccess = {
            enabled                     = true
            allowedRoles                = ["os:admin"]
            allowedKubernetesNamespaces = ["system-upgrade"]
          }
        }
      } : {})
      cluster = merge(
        {
          allowSchedulingOnControlPlanes = false
          apiServer = {
            certSANs = [local.network.api_vip]
          }
          discovery = {
            enabled = true
          }
          network = {
            cni = {
              name = "none"
            }
            # Secondary ranges are already allocated. Keep them reserved even
            # while Cilium and node interfaces operate on IPv4 only.
            podSubnets     = [local.network.pod_subnet, local.network.ipv6_pod_subnet]
            serviceSubnets = [local.network.service_subnet, local.network.ipv6_service_subnet]
          }
          proxy = {
            disabled = true
          }
        },
        each.value.role == "controlplane" ? {
          etcd = {
            # Preserve the existing etcd peer identities when SLAAC appears.
            advertisedSubnets = [local.network.node_subnet]
            extraArgs = {
              listen-metrics-urls = "http://127.0.0.1:2381"
              metrics             = "extensive"
            }
          }
        } : {},
        each.value.role == "controlplane" ? {
          controllerManager = {
            extraArgs = {
              bind-address             = "127.0.0.1"
              node-cidr-mask-size-ipv4 = "24"
              node-cidr-mask-size-ipv6 = "64"
            }
          }
          scheduler = {
            extraArgs = {
              bind-address = "127.0.0.1"
            }
          }
        } : {},
        # Only control-plane configurations carry the Talos-owned Cilium bootstrap manifest.
        each.value.role == "controlplane" ? {
          inlineManifests = [
            {
              name = "cilium"
              # The numbered bootstrap manifests are rendered from platform/cilium.
              contents = join("\n---\n", [
                for manifest in sort(fileset("${path.module}/../../platform/cilium/bootstrap", "*.yaml")) :
                trimspace(file("${path.module}/../../platform/cilium/bootstrap/${manifest}"))
              ])
            },
          ]
        } : {},
      )
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "HostnameConfig"
      auto       = "off"
      hostname   = each.key
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "FilesystemTrimConfig"
      interval   = "168h"
    }),
    yamlencode({
      apiVersion        = "v1alpha1"
      kind              = "SecurityProfileConfig"
      workloadIsolation = true
    })
    ], each.value.role == "controlplane" ? local.oidc_authentication_patch : [], contains(local.soci_workers, each.key) ? [
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "CRICustomizationConfig"
      name       = "90-soci-retain-layers"
      content    = <<-TOML
        [plugins."io.containerd.cri.v1.images"]
        discard_unpacked_layers = false
      TOML
    }),
    yamlencode({
      apiVersion = "v1alpha1"
      kind       = "ExtensionServiceConfig"
      name       = "soci-snapshotter"
      # Let kubelet start if an old registry cannot serve a cached snapshot.
      configFiles = [{
        mountPath = "/etc/soci-snapshotter-grpc/config.toml"
        content   = <<-TOML
          [cri_keychain]
          enable_keychain = true
          image_service_path = "/var/run/containerd/containerd.sock"

          [snapshotter]
          allow_invalid_mounts_on_restart = true
        TOML
      }]
    })
  ] : [])
}

removed {
  from = talos_machine_configuration_apply.node

  lifecycle {
    destroy = false
  }
}

resource "talos_machine_bootstrap" "cluster" {
  client_configuration = talos_machine_secrets.cluster.client_configuration
  endpoint             = local.control_plane_nodes[local.bootstrap_node_name].address
  node                 = local.control_plane_nodes[local.bootstrap_node_name].address

  lifecycle {
    precondition {
      condition     = contains(keys(local.control_plane_nodes), local.bootstrap_node_name)
      error_message = "Talos bootstrap must remain pinned to a configured control-plane node."
    }
  }

  depends_on = [talos_machine.worker_pve1]
}

moved {
  from = talos_image_factory_schematic.cluster[0]
  to   = talos_image_factory_schematic.cluster
}

moved {
  from = talos_machine_secrets.cluster[0]
  to   = talos_machine_secrets.cluster
}

moved {
  from = talos_machine_bootstrap.cluster[0]
  to   = talos_machine_bootstrap.cluster
}
