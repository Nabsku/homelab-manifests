terraform {
  required_version = ">= 1.13.0"

  required_providers {
    infisical = {
      source  = "infisical/infisical"
      version = ">= 0.20.32"
    }
  }
}

variable "projects" {
  description = "Reference a project by ID or manage its settings. Import existing projects before taking ownership."
  type = map(object({
    slug = string
    id   = optional(string)
    manage = optional(object({
      name                  = string
      description           = optional(string)
      has_delete_protection = optional(bool, true)
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for p in var.projects : (p.id == null) != (p.manage == null)])
    error_message = "Set exactly one of id or manage for each project."
  }
}

resource "infisical_project" "managed" {
  for_each = { for key, p in var.projects : key => p if p.manage != null }

  name                       = each.value.manage.name
  slug                       = each.value.slug
  description                = each.value.manage.description
  has_delete_protection      = each.value.manage.has_delete_protection
  should_create_default_envs = false
}

locals {
  projects = {
    for key, p in var.projects : key => {
      id   = p.manage == null ? p.id : infisical_project.managed[key].id
      slug = p.manage == null ? p.slug : infisical_project.managed[key].slug
    }
  }
}

variable "environments" {
  type = map(object({
    project = string
    name    = string
    slug    = string
  }))
  default = {}
}

resource "infisical_project_environment" "this" {
  for_each = var.environments

  project_id = local.projects[each.value.project].id
  name       = each.value.name
  slug       = each.value.slug
}

variable "folders" {
  description = "Folder names and parent paths in an existing or managed environment slug. No secret values."
  type = map(object({
    project     = string
    environment = string
    name        = string
    path        = string
  }))
  default = {}
}

resource "infisical_secret_folder" "this" {
  for_each = var.folders

  project_id       = local.projects[each.value.project].id
  environment_slug = each.value.environment
  name             = each.value.name
  folder_path      = each.value.path
  force_delete     = false

  depends_on = [infisical_project_environment.this]
}
