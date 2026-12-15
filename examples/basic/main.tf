provider "google" {}

# Reads the API key from the DOIT_API_TOKEN environment variable.
provider "doit" {}

module "doit_cloudconnect" {
  source = "../.."

  scope_kind = "gcp_project"
  project_id = var.project_id
}

output "service_account_email" {
  description = "Email of the service account DoiT impersonates"
  value       = module.doit_cloudconnect.service_account_email
}
