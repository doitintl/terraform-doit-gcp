locals {
  billing_grants = module.requirements.billing_grants
  billing_member = var.billing == null ? null : "serviceAccount:${module.requirements.billing_service_account_email}"
}

resource "google_billing_account_iam_member" "doit" {
  for_each = toset([for grant in local.billing_grants : grant.role if grant.target == "billing_account"])

  billing_account_id = var.billing.billing_account_id
  role               = each.value
  member             = local.billing_member
}

resource "google_bigquery_dataset_access" "billing_export" {
  for_each = toset([for grant in local.billing_grants : grant.role if grant.target == "export_dataset" && var.billing.grant_export_access])

  project       = var.billing.export_project_id
  dataset_id    = var.billing.export_dataset_id
  role          = each.value
  user_by_email = module.requirements.billing_service_account_email
}

resource "time_sleep" "billing_iam_propagation" {
  count = var.billing == null ? 0 : 1

  create_duration = var.iam_propagation_wait

  depends_on = [
    google_billing_account_iam_member.doit,
    google_bigquery_dataset_access.billing_export,
  ]
}

resource "doit_billing_v2_gcp_account" "this" {
  count = var.billing == null ? 0 : 1

  billing_account_id = var.billing.billing_account_id
  export_project_id  = var.billing.export_project_id
  export_dataset_id  = var.billing.export_dataset_id

  depends_on = [time_sleep.billing_iam_propagation]
}
