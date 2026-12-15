# Address moves from the per-resource layout. Remove after every state has applied them.

moved {
  from = zitadel_project.platform
  to   = zitadel_project.this["platform"]
}

moved {
  from = zitadel_project.jellyfin
  to   = zitadel_project.this["jellyfin"]
}

moved {
  from = zitadel_project.jellystat
  to   = zitadel_project.this["jellystat"]
}

moved {
  from = zitadel_project.digarr
  to   = zitadel_project.this["digarr"]
}

moved {
  from = zitadel_project_role.argocd_admin
  to   = zitadel_project_role.this["argocd_admin"]
}

moved {
  from = zitadel_project_role.grafana_admin
  to   = zitadel_project_role.this["grafana_admin"]
}

moved {
  from = zitadel_project_role.grafana_viewer
  to   = zitadel_project_role.this["grafana_viewer"]
}

moved {
  from = zitadel_project_role.vaultsmith_operator
  to   = zitadel_project_role.this["vaultsmith_operator"]
}

moved {
  from = zitadel_project_role.wanderer_user
  to   = zitadel_project_role.this["wanderer_user"]
}

moved {
  from = zitadel_project_role.burrito_operator
  to   = zitadel_project_role.this["burrito_operator"]
}

moved {
  from = zitadel_project_role.prometheus_operator
  to   = zitadel_project_role.this["prometheus_operator"]
}

moved {
  from = zitadel_project_role.jellyfin_user
  to   = zitadel_project_role.this["jellyfin_user"]
}

moved {
  from = zitadel_project_role.jellystat_owner
  to   = zitadel_project_role.this["jellystat_owner"]
}

moved {
  from = zitadel_project_role.digarr_owner
  to   = zitadel_project_role.this["digarr_owner"]
}

moved {
  from = zitadel_user_grant.argocd_admin
  to   = zitadel_user_grant.owner["platform"]
}

moved {
  from = zitadel_user_grant.jellyfin_user
  to   = zitadel_user_grant.owner["jellyfin"]
}

moved {
  from = zitadel_user_grant.jellystat_owner
  to   = zitadel_user_grant.owner["jellystat"]
}

moved {
  from = zitadel_user_grant.digarr_owner
  to   = zitadel_user_grant.owner["digarr"]
}

moved {
  from = zitadel_application_oidc.argocd
  to   = zitadel_application_oidc.this["argocd"]
}

moved {
  from = zitadel_application_oidc.grafana
  to   = zitadel_application_oidc.this["grafana"]
}

moved {
  from = zitadel_application_oidc.vaultsmith
  to   = zitadel_application_oidc.this["vaultsmith"]
}

moved {
  from = zitadel_application_oidc.wanderer
  to   = zitadel_application_oidc.this["wanderer"]
}

moved {
  from = zitadel_application_oidc.burrito
  to   = zitadel_application_oidc.this["burrito"]
}

moved {
  from = zitadel_application_oidc.homepage
  to   = zitadel_application_oidc.this["homepage"]
}

moved {
  from = zitadel_application_oidc.prometheus
  to   = zitadel_application_oidc.this["prometheus"]
}

moved {
  from = zitadel_application_oidc.protect_stream
  to   = zitadel_application_oidc.this["protect_stream"]
}

moved {
  from = zitadel_application_oidc.digarr
  to   = zitadel_application_oidc.this["digarr"]
}

moved {
  from = zitadel_application_oidc.jellyfin
  to   = zitadel_application_oidc.this["jellyfin"]
}

moved {
  from = zitadel_application_oidc.jellystat
  to   = zitadel_application_oidc.this["jellystat"]
}

moved {
  from = zitadel_application_oidc.radarr
  to   = zitadel_application_oidc.this["radarr"]
}

# Adopt the Paperless objects from the retired terraform/zitadel-paperless root.
# The client secret stays in Infisical; it cannot be read back on import.
import {
  to = zitadel_project.this["paperless"]
  id = "403826398407426897:${zitadel_organization.homelab.id}"
}

import {
  to = zitadel_project_role.this["paperless_user"]
  id = "403826398407426897:paperless_user:${zitadel_organization.homelab.id}"
}

import {
  to = zitadel_user_grant.owner["paperless"]
  id = "403826398625531310:${one(data.zitadel_human_users.owner.user_ids)}:${zitadel_organization.homelab.id}"
}

import {
  to = zitadel_application_oidc.this["paperless"]
  id = "403826398541644625:403826398407426897:${zitadel_organization.homelab.id}"
}
