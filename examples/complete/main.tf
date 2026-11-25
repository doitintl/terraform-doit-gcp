provider "google" {}

# Reads the API key from the DOIT_API_TOKEN environment variable.
provider "doit" {}

module "doit_cloudconnect" {
  source = "../.."

  scope_kind      = "gcp_organization"
  organization_id = var.organization_id
  project_id      = var.project_id
  features        = ["core", "bigquery-finops"]

  bigquery_finops_location = "EU"

  billing = {
    billing_account_id = var.billing_account_id
    export_project_id  = var.project_id
    export_dataset_id  = var.billing_export_dataset_id
  }
}

output "connection_id" {
  description = "ID of the Cloud Connect connection"
  value       = module.doit_cloudconnect.connection_id
}

output "billing_account_status" {
  description = "Status of the billing account connection"
  value       = module.doit_cloudconnect.billing_account_status
}
