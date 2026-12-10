variable "billing_account_id" {
  description = "ID of the billing account to connect, for example `012345-6789AB-CDEF01`."
  type        = string
}

variable "export_project_id" {
  description = "Project that holds the BigQuery dataset of the detailed usage cost export."
  type        = string
}

variable "export_dataset_id" {
  description = "BigQuery dataset the detailed usage cost export writes into. The export must already be enabled in the Cloud Billing console, because Google offers no API for it."
  type        = string
}

variable "grant_export_access" {
  description = "Set to false when DoiT's billing service account can already read the export dataset, for example after connecting billing in the DoiT Console; otherwise the apply fails with `Unable to create DatasetAccess, existing object already found`."
  type        = bool
  default     = true
}

variable "iam_propagation_wait" {
  description = "How long to wait after the IAM changes before registering with DoiT. DoiT refuses a registration until Google has applied the changes, which Google documents as typically 2 minutes and sometimes 7 or more."
  type        = string
  default     = "7m"
}
