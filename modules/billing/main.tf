module "requirements" {
  source = "../billing-requirements"
}

locals {
  service_account_email = module.requirements.service_account_email
  grants                = module.requirements.grants
}

resource "google_billing_account_iam_member" "doit" {
  for_each = toset([for grant in local.grants : grant.role if grant.target == "billing_account"])

  billing_account_id = var.billing_account_id
  role               = each.value
  member             = "serviceAccount:${local.service_account_email}"
}

resource "google_bigquery_dataset_access" "billing_export" {
  for_each = toset([for grant in local.grants : grant.role if grant.target == "export_dataset" && var.grant_export_access])

  project       = var.export_project_id
  dataset_id    = var.export_dataset_id
  role          = each.value
  user_by_email = local.service_account_email
}

resource "time_sleep" "iam_propagation" {
  create_duration = var.iam_propagation_wait

  depends_on = [
    google_billing_account_iam_member.doit,
    google_bigquery_dataset_access.billing_export,
  ]
}

resource "doit_billing_v2_gcp_account" "this" {
  billing_account_id = var.billing_account_id
  export_project_id  = var.export_project_id
  export_dataset_id  = var.export_dataset_id

  depends_on = [time_sleep.iam_propagation]
}
