output "connection_id" {
  description = "ID of the Cloud Connect connection"
  value       = doit_cloudconnect_gcp_connection.this.id
}

output "service_account_email" {
  description = "Email of the service account DoiT impersonates"
  value       = google_service_account.doit.email
}

output "role_id" {
  description = "ID of the custom IAM role granted to the service account"
  value       = local.role_id
}

output "billing_account_status" {
  description = "Status of the billing account connection: `pending` until DoiT has activated it, then `active` or `failed`. Null when no billing account is connected."
  value       = var.billing == null ? null : doit_billing_gcp_account.this[0].status
}
