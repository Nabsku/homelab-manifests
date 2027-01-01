moved {
  from = zitadel_application_oidc.this["prometheus"]
  to   = zitadel_application_oidc.retired_prometheus["prometheus"]
}

removed {
  from = zitadel_application_oidc.retired_prometheus
  lifecycle {
    destroy = true
  }
}

moved {
  from = zitadel_project_role.this["prometheus_operator"]
  to   = zitadel_project_role.retired_prometheus["prometheus_operator"]
}

removed {
  from = zitadel_project_role.retired_prometheus
  lifecycle {
    destroy = true
  }
}
