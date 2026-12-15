variable "organization_id" {
  description = "Numeric Google Cloud organization ID to connect"
  type        = string
}

variable "project_id" {
  description = "Project that hosts the DoiT service account and the billing export dataset"
  type        = string
}

variable "billing_account_id" {
  description = "Billing account to connect, for example 012345-6789AB-CDEF01"
  type        = string
}

variable "billing_export_dataset_id" {
  description = "Dataset that receives the billing account's detailed usage cost export"
  type        = string
}
