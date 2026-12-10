output "setup" {
  description = "Parameters of DoiT's Google Cloud setup artifact"
  value       = jsondecode(local.artifact.parameters)

  precondition {
    condition     = local.artifact.requirements_satisfied
    error_message = "DoiT cannot set up this connection: ${jsonencode(concat(data.doit_cloudconnect_v2_gcp_requirements.this.preconditions.findings, data.doit_cloudconnect_v2_gcp_requirements.this.identity.findings, local.artifact.findings))}"
  }
}

output "catalog_version" {
  description = "Feature catalog version the requirements were resolved against"
  value       = data.doit_cloudconnect_v2_gcp_requirements.this.catalog_version
}

output "billing_service_account_email" {
  description = "DoiT service account that reads the billing account"
  value       = one(data.doit_billing_v2_gcp_requirements.this[*].service_account_email)
}

output "billing_grants" {
  description = "IAM roles to grant to the billing service account"
  value       = var.billing ? data.doit_billing_v2_gcp_requirements.this[0].grants : []
}
