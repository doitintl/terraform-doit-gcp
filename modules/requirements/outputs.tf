output "setup" {
  description = "What to create in Google Cloud for the connection"
  value = {
    project_id               = local.requirements.identity.service_account_project_id
    service_account_id       = local.requirements.identity.service_account_id
    customer_binding         = local.requirements.identity.customer_binding
    impersonation_member     = local.requirements.identity.impersonation_principal
    impersonation_role       = local.requirements.identity.impersonation_role
    permissions              = local.requirements.permissions
    prerequisite_permissions = flatten([for scope in local.requirements.additional_scopes : scope.permissions if scope.scope_kind == "gcp_project"])
    role_id                  = local.parameters.roleId
    prerequisite_role_id     = lookup(local.parameters, "prerequisiteRoleId", null)
    enable_services          = lookup(local.parameters, "enableServices", [])
  }

  precondition {
    condition     = local.artifact.requirements_satisfied
    error_message = "DoiT cannot set up this connection: ${jsonencode(concat(local.requirements.preconditions.findings, local.requirements.identity.findings, local.artifact.findings))}"
  }
}

output "catalog_version" {
  description = "Feature catalog version the requirements were resolved against"
  value       = local.requirements.catalog_version
}
