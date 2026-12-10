output "status" {
  description = "Status of the billing account connection: `pending` until DoiT has activated it, then `active` or `failed`."
  value       = doit_billing_v2_gcp_account.this.status
}

output "failure_reason" {
  description = "Why DoiT could not activate the billing account connection, when status is `failed`"
  value       = doit_billing_v2_gcp_account.this.failure_reason
}

output "service_account_email" {
  description = "DoiT service account that reads the billing account and the export dataset"
  value       = local.service_account_email
}
