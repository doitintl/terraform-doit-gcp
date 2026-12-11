variable "scope_kind" {
  type = string
}

variable "organization_id" {
  type = string
}

variable "project_id" {
  type = string
}

variable "dataset_id" {
  type = string
}

variable "service_account_id" {
  type = string
}

variable "role_id" {
  type = string
}

variable "features" {
  type = set(string)
}

variable "bigquery_finops_location" {
  type = string
}

variable "policy_version" {
  type = string
}
