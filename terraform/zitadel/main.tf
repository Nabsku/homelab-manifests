locals {
  argocd_groups_claim_script = <<-EOT
    function groupsClaim(ctx, api) {
      if (ctx.v1.user.grants === undefined || ctx.v1.user.grants.count == 0) {
        return;
      }

      const client = ctx.v1.application.getClientId();
      if (client === "${nonsensitive(zitadel_application_oidc.argocd_mcp.client_id)}") return;
      let grants = [];
      let nativeAdmin = false;
      ctx.v1.user.grants.grants.forEach((claim) => {
        claim.roles.forEach((role) => {
          if (role === "admin" && claim.projectId === "${zitadel_project.this["platform"].id}" &&
              claim.userGrantResourceOwner === "${zitadel_organization.homelab.id}") nativeAdmin = true;
          grants.push(role);
        });
      });

      api.v1.claims.setClaim("groups", grants);
      if (client === "${nonsensitive(zitadel_application_oidc.this["argocd"].client_id)}" && nativeAdmin) {
        api.v1.claims.setClaim("argocd_groups", ["native:argocd-admins"]);
      }
    }
  EOT
}

resource "zitadel_organization" "homelab" {
  name = var.zitadel_org_name

  lifecycle {
    prevent_destroy = true
  }
}

data "zitadel_human_users" "owner" {
  org_id            = zitadel_organization.homelab.id
  login_name        = var.zitadel_argocd_admin_login_name
  login_name_method = "TEXT_QUERY_METHOD_EQUALS"
}

resource "zitadel_action" "argocd_groups_claim" {
  name            = "groupsClaim"
  org_id          = zitadel_organization.homelab.id
  script          = local.argocd_groups_claim_script
  timeout         = "10s"
  allowed_to_fail = true
}

resource "zitadel_trigger_actions" "argocd_groups_pre_userinfo" {
  action_ids   = [zitadel_action.argocd_groups_claim.id]
  flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
  org_id       = zitadel_organization.homelab.id
  trigger_type = "TRIGGER_TYPE_PRE_USERINFO_CREATION"
}

resource "zitadel_trigger_actions" "argocd_groups_pre_access_token" {
  action_ids   = [zitadel_action.argocd_groups_claim.id, zitadel_action.argocd_access.id]
  flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
  org_id       = zitadel_organization.homelab.id
  trigger_type = "TRIGGER_TYPE_PRE_ACCESS_TOKEN_CREATION"
}

resource "zitadel_machine_user" "terraform" {
  name              = "Terraform automation"
  user_name         = "terraform-automation"
  description       = "Manual Burrito runner for the homelab ZITADEL layer."
  org_id            = zitadel_organization.homelab.id
  access_token_type = "ACCESS_TOKEN_TYPE_JWT"
  with_secret       = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_org_member" "terraform" {
  org_id  = zitadel_organization.homelab.id
  user_id = zitadel_machine_user.terraform.id
  roles   = ["ORG_OWNER"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "zitadel_project_member" "terraform_platform" {
  org_id     = zitadel_organization.homelab.id
  project_id = zitadel_project.this["platform"].id
  user_id    = zitadel_machine_user.terraform.id
  roles      = ["PROJECT_OWNER"]
}

resource "zitadel_machine_key" "terraform" {
  org_id   = zitadel_organization.homelab.id
  user_id  = zitadel_machine_user.terraform.id
  key_type = "KEY_TYPE_JSON"
}
