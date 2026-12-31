variable "scope_kind" {
  description = "What DoiT gets access to: `gcp_organization`, `gcp_project` or `gcp_dataset`."
  type        = string

  validation {
    condition     = contains(["gcp_organization", "gcp_project", "gcp_dataset"], var.scope_kind)
    error_message = "scope_kind must be gcp_organization, gcp_project or gcp_dataset."
  }
}

variable "organization_id" {
  description = "Numeric organization ID. Required when scope_kind is gcp_organization."
  type        = string
  default     = null

  validation {
    condition     = var.organization_id == null ? true : can(regex("^[1-9][0-9]{0,24}$", var.organization_id))
    error_message = "organization_id must be a numeric organization ID."
  }
}

variable "project_id" {
  description = "For gcp_project, the project to connect. For gcp_dataset, the project that holds the dataset. For gcp_organization, the project that hosts the service account DoiT impersonates."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a Google Cloud project ID."
  }
}

variable "dataset_id" {
  description = "BigQuery dataset to connect. Required when scope_kind is gcp_dataset."
  type        = string
  default     = null
}

variable "service_account_id" {
  description = "Account ID (the part of the email before `@`) of the service account to create for DoiT. Required when scope_kind is gcp_dataset; otherwise DoiT's default is used."
  type        = string
  default     = null
}

variable "role_id" {
  description = "ID of the custom IAM role to create. Null uses DoiT's default."
  type        = string
  default     = null
}

variable "features" {
  description = "Cloud Connect features to enable. Organizations and projects need `core`; datasets offer only dataset features. Which features are offered depends on your DoiT subscription and the scope; for example `attribute` is offered for projects only."
  type        = set(string)
  default     = ["core"]
}

variable "bigquery_finops_location" {
  description = "BigQuery location of the log-sink dataset of the `bigquery-finops` feature. Null uses DoiT's default (US)."
  type        = string
  default     = null
}

variable "policy_version" {
  description = "Policy snapshot (`YYYY-MM-DD`) that fixes the permissions of the custom role. Null follows DoiT's latest snapshot, so a new snapshot that adds permissions changes the role on your next plan."
  type        = string
  default     = null
}

variable "billing" {
  description = "Connects a billing account to DoiT, for customers who do not buy Google Cloud through DoiT. The detailed usage cost export must already be enabled into this dataset in the Cloud Billing console, because Google offers no API for it. For new connections, set detect_existing_export_access to true to leave existing direct dataset grants in place. Keep that setting unchanged after the first apply. Set grant_export_access to false to skip both the check and the dataset grant. A connection of the same billing account and export that DoiT already holds is taken over, and removing `billing` then disconnects it. Null connects no billing account."
  type = object({
    billing_account_id            = string
    export_project_id             = string
    export_dataset_id             = string
    grant_export_access           = optional(bool, true)
    detect_existing_export_access = optional(bool, false)
  })
  default = null
}

variable "iam_propagation_timeout" {
  description = "How long to keep retrying the registration with DoiT while Google applies the IAM changes. DoiT refuses a registration until then, which Google documents as typically 2 minutes and sometimes 7 or more."
  type        = string
  default     = "15m"
}
