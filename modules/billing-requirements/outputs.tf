output "service_account_email" {
  description = "DoiT service account that reads the billing account"
  value       = data.doit_billing_v2_gcp_requirements.this.service_account_email
}

output "grants" {
  description = "IAM roles to grant to the billing service account"
  value       = data.doit_billing_v2_gcp_requirements.this.grants
}
