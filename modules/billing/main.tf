module "requirements" {
  source = "../billing-requirements"
}

locals {
  service_account_email = module.requirements.service_account_email
  grants                = module.requirements.grants
  export_roles          = toset([for grant in local.grants : grant.role if grant.target == "export_dataset" && var.grant_export_access])
  detect_access         = var.detect_existing_export_access && length(local.export_roles) > 0
  access_keys           = { for role in local.export_roles : role => jsonencode([var.export_project_id, var.export_dataset_id, local.service_account_email, role]) }
  legacy_roles = {
    READER = "roles/bigquery.dataViewer"
    WRITER = "roles/bigquery.dataEditor"
    OWNER  = "roles/bigquery.dataOwner"
  }
}

data "google_bigquery_dataset" "export" {
  count = local.detect_access ? 1 : 0

  project    = var.export_project_id
  dataset_id = var.export_dataset_id
}

# Record ownership once per dataset, principal and role. Recomputing it from the
# live ACL on every plan would revoke our own grant on the second apply.
resource "null_resource" "export_access" {
  for_each = local.detect_access ? { for role, key in local.access_keys : key => role } : {}

  triggers = {
    existing = tostring(anytrue([
      for entry in data.google_bigquery_dataset.export[0].access :
      (entry.user_by_email == local.service_account_email || entry.iam_member == "serviceAccount:${local.service_account_email}") &&
      try(length(entry.condition), 0) == 0 &&
      try(local.legacy_roles[entry.role], entry.role) == each.value
    ]))
  }

  lifecycle {
    ignore_changes = [triggers]
  }
}

resource "google_billing_account_iam_member" "doit" {
  for_each = toset([for grant in local.grants : grant.role if grant.target == "billing_account"])

  billing_account_id = var.billing_account_id
  role               = each.value
  member             = "serviceAccount:${local.service_account_email}"
}

resource "google_bigquery_dataset_access" "billing_export" {
  for_each = toset([
    for role in local.export_roles : role
    if local.detect_access ? null_resource.export_access[local.access_keys[role]].triggers.existing == "false" : true
  ])

  project       = var.export_project_id
  dataset_id    = var.export_dataset_id
  role          = each.value
  user_by_email = local.service_account_email
}

resource "doit_billing_v2_gcp_account" "this" {
  billing_account_id = var.billing_account_id
  export_project_id  = var.export_project_id
  export_dataset_id  = var.export_dataset_id

  timeouts = {
    create = var.iam_propagation_timeout
  }

  depends_on = [
    google_billing_account_iam_member.doit,
    google_bigquery_dataset_access.billing_export,
  ]
}
