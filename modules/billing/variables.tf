variable "billing_account_id" {
  description = "ID of the billing account to connect, for example `012345-6789AB-CDEF01`. A connection of the same billing account and export that DoiT already holds is taken over, and destroying this module then disconnects it."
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
  description = "Set to false when DoiT's billing service account can already read the export dataset, for example after connecting billing in the DoiT Console; this skips both detection and creation of dataset grants."
  type        = bool
  default     = true
}

variable "detect_existing_export_access" {
  description = "For a new connection, check the dataset for an existing direct grant before creating one. Keep this setting unchanged after the first apply. Setting grant_export_access to false skips both the check and the grant."
  type        = bool
  default     = false
}

variable "iam_propagation_timeout" {
  description = "How long to keep retrying the registration with DoiT while Google applies the IAM changes. DoiT refuses a registration until then, which Google documents as typically 2 minutes and sometimes 7 or more."
  type        = string
  default     = "15m"
}
