output "setup" {
  description = "Parameters of DoiT's Google Cloud setup artifact"
  value       = jsondecode(local.artifact.parameters)
}

output "requirements_satisfied" {
  description = "Whether DoiT can set up the connection as requested"
  value       = local.artifact.requirements_satisfied
}

output "findings" {
  description = "Why DoiT cannot set up the connection, as JSON"
  value       = jsonencode(local.artifact.findings)
}

output "catalog_version" {
  description = "Feature catalog version the requirements were resolved against"
  value       = data.doit_cloudconnect_gcp_requirements.this.catalog_version
}

output "billing_service_account_email" {
  description = "DoiT service account that reads the billing account"
  value       = one(data.doit_billing_gcp_requirements.this[*].service_account_email)
}

output "billing_grants" {
  description = "IAM roles to grant to the billing service account"
  value       = var.billing ? data.doit_billing_gcp_requirements.this[0].grants : []
}
