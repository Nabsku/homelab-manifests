variable "roles" {
  description = "Set project to a project key or explicitly null for an organization role. Conditions use Infisical's JSON syntax."
  type = map(object({
    project = string
    name    = string
    slug    = string
    permissions = list(object({
      subject    = string
      action     = set(string)
      conditions = optional(string)
      inverted   = optional(bool)
    }))
  }))
  default = {}
}

resource "infisical_org_role" "this" {
  for_each = { for key, role in var.roles : key => role if role.project == null }

  name        = each.value.name
  slug        = each.value.slug
  permissions = each.value.permissions
}

resource "infisical_project_role" "this" {
  for_each = { for key, role in var.roles : key => role if role.project != null }

  project_id     = local.projects[each.value.project].id
  name           = each.value.name
  slug           = each.value.slug
  permissions_v2 = each.value.permissions
}

variable "identities" {
  type = map(object({
    name                  = string
    organization_id       = optional(string)
    project               = optional(string)
    role                  = optional(string, "no-access")
    has_delete_protection = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = alltrue([for i in var.identities : (i.organization_id == null) != (i.project == null)])
    error_message = "Set exactly one of organization_id or project for each identity."
  }
}

resource "infisical_identity" "this" {
  for_each = { for key, i in var.identities : key => i if i.organization_id != null }

  org_id                = each.value.organization_id
  name                  = each.value.name
  role                  = each.value.role
  has_delete_protection = each.value.has_delete_protection

  depends_on = [infisical_org_role.this]
}

resource "infisical_project_scoped_identity" "this" {
  for_each = { for key, i in var.identities : key => i if i.project != null }

  project_id            = local.projects[each.value.project].id
  name                  = each.value.name
  roles                 = [{ role_slug = each.value.role }]
  has_delete_protection = each.value.has_delete_protection

  depends_on = [infisical_project_role.this]
}

locals {
  identity_ids = merge(
    { for key, i in infisical_identity.this : key => i.id },
    { for key, i in infisical_project_scoped_identity.this : key => i.id }
  )
}

variable "memberships" {
  description = "Project roles for organization identities."
  type = map(object({
    project  = string
    identity = string
    roles    = list(string)
  }))
  default = {}
}

resource "infisical_project_identity" "this" {
  for_each = var.memberships

  project_id  = local.projects[each.value.project].id
  identity_id = infisical_identity.this[each.value.identity].id
  roles       = [for slug in each.value.roles : { role_slug = slug }]

  depends_on = [infisical_project_role.this]
}

variable "grants" {
  description = "Permanent identity privileges. Conditions use Infisical's JSON syntax."
  type = map(object({
    project  = string
    identity = string
    slug     = string
    permissions = list(object({
      subject    = string
      action     = set(string)
      conditions = optional(string)
      inverted   = optional(bool)
    }))
  }))
  default = {}
}

resource "infisical_project_identity_specific_privilege" "this" {
  for_each = var.grants

  project_slug   = local.projects[each.value.project].slug
  identity_id    = local.identity_ids[each.value.identity]
  slug           = each.value.slug
  is_temporary   = false
  permissions_v2 = each.value.permissions

  lifecycle {
    precondition {
      condition     = var.identities[each.value.identity].project == null || var.identities[each.value.identity].project == each.value.project
      error_message = "A project identity can only receive grants in its own project."
    }
  }

  depends_on = [infisical_project_identity.this]
}

output "identity_ids" {
  description = "Machine identity IDs keyed by the configured identity name."
  value       = local.identity_ids
}
