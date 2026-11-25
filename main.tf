locals {
  is_organization = var.scope_kind == "gcp_organization"
  is_dataset      = var.scope_kind == "gcp_dataset"
}

module "requirements" {
  source = "./modules/requirements"

  scope_kind               = var.scope_kind
  organization_id          = var.organization_id
  project_id               = var.project_id
  dataset_id               = var.dataset_id
  service_account_id       = var.service_account_id
  role_id                  = var.role_id
  features                 = var.features
  bigquery_finops_location = var.bigquery_finops_location
  billing                  = var.billing != null
}

locals {
  setup      = module.requirements.setup
  sa_project = local.setup.projectId
  role_id    = local.setup.roleId

  prerequisite_permissions = lookup(local.setup, "prerequisitePermissions", [])
  enable_services          = lookup(local.setup, "enableServices", [])
}

resource "google_project_service" "this" {
  for_each = toset(local.enable_services)

  project            = local.sa_project
  service            = each.value
  disable_on_destroy = false
}

resource "google_service_account" "doit" {
  project      = local.sa_project
  account_id   = local.setup.serviceAccountId
  display_name = "DoiT Console"
  description  = local.setup.customerBinding

  lifecycle {
    precondition {
      condition     = module.requirements.requirements_satisfied
      error_message = "DoiT cannot set up this connection: ${module.requirements.findings}"
    }
  }

  depends_on = [google_project_service.this]
}

resource "google_organization_iam_custom_role" "doit" {
  count = local.is_organization ? 1 : 0

  org_id      = var.organization_id
  role_id     = local.role_id
  title       = "DoiT Console Service Account"
  permissions = local.setup.permissions
}

resource "google_organization_iam_member" "doit" {
  count = local.is_organization ? 1 : 0

  org_id = var.organization_id
  role   = google_organization_iam_custom_role.doit[0].name
  member = google_service_account.doit.member
}

resource "google_project_iam_custom_role" "doit" {
  count = local.is_organization ? 0 : 1

  project     = local.sa_project
  role_id     = local.role_id
  title       = local.is_dataset ? "DoiT Console dataset access role" : "DoiT Console Service Account"
  permissions = local.setup.permissions
}

resource "google_project_iam_member" "doit" {
  count = var.scope_kind == "gcp_project" ? 1 : 0

  project = local.sa_project
  role    = google_project_iam_custom_role.doit[0].name
  member  = google_service_account.doit.member
}

resource "google_bigquery_dataset_iam_member" "doit" {
  count = local.is_dataset ? 1 : 0

  project    = local.sa_project
  dataset_id = var.dataset_id
  role       = google_project_iam_custom_role.doit[0].name
  member     = google_service_account.doit.member
}

resource "google_project_iam_custom_role" "dataset_project" {
  count = length(local.prerequisite_permissions) > 0 ? 1 : 0

  project     = local.sa_project
  role_id     = local.setup.prerequisiteRoleId
  title       = "DoiT Console dataset project access role"
  permissions = local.prerequisite_permissions
}

resource "google_project_iam_member" "dataset_project" {
  count = length(local.prerequisite_permissions) > 0 ? 1 : 0

  project = local.sa_project
  role    = google_project_iam_custom_role.dataset_project[0].name
  member  = google_service_account.doit.member
}

resource "google_service_account_iam_member" "doit_impersonation" {
  service_account_id = google_service_account.doit.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = local.setup.impersonationMember
}

resource "time_sleep" "iam_propagation" {
  create_duration = var.iam_propagation_wait

  triggers = {
    role        = local.role_id
    permissions = sha256(jsonencode(local.setup.permissions))
  }

  depends_on = [
    google_organization_iam_member.doit,
    google_project_iam_member.doit,
    google_bigquery_dataset_iam_member.doit,
    google_project_iam_member.dataset_project,
    google_service_account_iam_member.doit_impersonation,
  ]
}

resource "doit_cloudconnect_gcp_connection" "this" {
  scope_kind      = var.scope_kind
  organization_id = local.is_organization ? var.organization_id : null
  project_id      = local.is_organization ? null : var.project_id
  dataset_id      = local.is_dataset ? var.dataset_id : null
  role_id         = local.role_id
  feature_ids     = var.features
  catalog_version = module.requirements.catalog_version

  service_account = {
    email      = google_service_account.doit.email
    unique_id  = google_service_account.doit.unique_id
    project_id = local.sa_project
  }

  feature_inputs = var.bigquery_finops_location == null ? null : {
    bigquery_finops = { location = var.bigquery_finops_location }
  }

  depends_on = [time_sleep.iam_propagation]
}
