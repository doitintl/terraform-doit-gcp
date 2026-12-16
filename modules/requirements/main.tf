locals {
  is_organization = var.scope_kind == "gcp_organization"
  is_dataset      = var.scope_kind == "gcp_dataset"
}

data "doit_cloudconnect_v2_gcp_requirements" "this" {
  scope_kind      = var.scope_kind
  organization_id = local.is_organization ? var.organization_id : null
  project_id      = local.is_organization ? null : var.project_id
  dataset_id      = local.is_dataset ? var.dataset_id : null
  feature_ids     = var.features
  policy_version  = var.policy_version

  feature_inputs = var.bigquery_finops_location == null ? null : {
    bigquery_finops = { location = var.bigquery_finops_location }
  }

  identity_inputs = {
    project_id         = local.is_organization ? var.project_id : null
    service_account_id = var.service_account_id
    role_id            = var.role_id
  }

  lifecycle {
    precondition {
      condition     = !local.is_organization || var.organization_id != null
      error_message = "organization_id is required when scope_kind is gcp_organization."
    }
    precondition {
      condition     = !local.is_dataset || (var.dataset_id != null && var.service_account_id != null)
      error_message = "dataset_id and service_account_id are required when scope_kind is gcp_dataset."
    }
  }
}

locals {
  requirements = data.doit_cloudconnect_v2_gcp_requirements.this

  # The default role IDs and the services to enable have no typed attribute
  # yet, so they come from the parameters of DoiT's gcloud setup script. The
  # parameters are null when DoiT refuses the setup; the precondition of the
  # setup output then reports the reason.
  artifact   = one([for artifact in local.requirements.artifacts : artifact if artifact.artifact_id == "gcp-gcloud-setup"])
  parameters = jsondecode(coalesce(local.artifact.parameters, "{}"))
}
