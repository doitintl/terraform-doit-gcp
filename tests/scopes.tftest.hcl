mock_provider "google" {}
mock_provider "doit" {}
mock_provider "time" {}

override_module {
  target = module.requirements
  outputs = {
    catalog_version               = "catalog-1"
    billing_service_account_email = null
    billing_grants                = []
    setup = {
      projectId           = "example-project"
      serviceAccountId    = "doit-cmp"
      roleId              = "doit_cmp_role"
      permissions         = ["resourcemanager.projects.get"]
      impersonationMember = "serviceAccount:impersonator@example-doit.iam.gserviceaccount.com"
      customerBinding     = "doit-cloud-connect-owner:0000000000000000000000000000000000000000000000000000000000000000"
      enableServices      = ["cloudresourcemanager.googleapis.com", "serviceusage.googleapis.com"]
    }
  }
}

variables {
  scope_kind = "gcp_project"
  project_id = "example-project"
}

run "project_grants_the_role_on_the_project" {
  command = plan

  assert {
    condition     = length(google_project_iam_member.doit) == 1 && length(google_organization_iam_member.doit) == 0 && length(google_bigquery_dataset_access.doit) == 0
    error_message = "a project connection must bind the role on the project only"
  }

  assert {
    condition     = google_service_account.doit.description == "doit-cloud-connect-owner:0000000000000000000000000000000000000000000000000000000000000000"
    error_message = "the service account must carry DoiT's customer marker"
  }

  assert {
    condition     = length(google_project_service.this) == 2
    error_message = "the services DoiT asks for must be enabled"
  }

  assert {
    condition     = google_service_account_iam_member.doit_impersonation.member == "serviceAccount:impersonator@example-doit.iam.gserviceaccount.com" && google_service_account_iam_member.doit_impersonation.role == "roles/iam.serviceAccountTokenCreator"
    error_message = "DoiT must be allowed to impersonate the service account"
  }

  assert {
    condition     = doit_cloudconnect_v2_gcp_connection.this.catalog_version == "catalog-1" && doit_cloudconnect_v2_gcp_connection.this.role_id == "doit_cmp_role"
    error_message = "the connection must register the catalog version and role DoiT returned"
  }

  assert {
    condition     = length(doit_billing_gcp_account.this) == 0
    error_message = "no billing account is connected unless billing is set"
  }
}

run "organization_grants_the_role_on_the_organization" {
  command = plan

  variables {
    scope_kind      = "gcp_organization"
    organization_id = "123456789012"
  }

  assert {
    condition     = length(google_organization_iam_custom_role.doit) == 1 && length(google_organization_iam_member.doit) == 1 && length(google_project_iam_custom_role.doit) == 0
    error_message = "an organization connection must bind an organization role"
  }

  assert {
    condition     = doit_cloudconnect_v2_gcp_connection.this.organization_id == "123456789012"
    error_message = "an organization connection must register the organization"
  }
}

run "dataset_grants_the_role_on_the_dataset_and_the_project_prerequisites" {
  command = plan

  variables {
    scope_kind         = "gcp_dataset"
    dataset_id         = "example_dataset"
    service_account_id = "doit-dataset"
    features           = ["example-dataset-feature"]
  }

  override_module {
    target = module.requirements
    outputs = {
      catalog_version               = "catalog-1"
      billing_service_account_email = null
      billing_grants                = []
      setup = {
        projectId               = "example-project"
        serviceAccountId        = "doit-dataset"
        roleId                  = "doit_cmp_dataset_doit_dataset"
        prerequisiteRoleId      = "doit_cmp_dataset_project_doit_dataset"
        permissions             = ["bigquery.tables.getData"]
        prerequisitePermissions = ["bigquery.jobs.create"]
        impersonationMember     = "serviceAccount:impersonator@example-doit.iam.gserviceaccount.com"
        customerBinding         = "doit-cloud-connect-owner:0000000000000000000000000000000000000000000000000000000000000000"
      }
    }
  }

  assert {
    condition     = length(google_bigquery_dataset_access.doit) == 1 && length(google_project_iam_member.doit) == 0
    error_message = "a dataset connection must bind its role on the dataset, not the project"
  }

  assert {
    condition     = google_project_iam_custom_role.dataset_project[0].role_id == "doit_cmp_dataset_project_doit_dataset" && length(google_project_iam_member.dataset_project) == 1
    error_message = "the project-level prerequisites must be granted"
  }

  assert {
    condition     = length(google_project_service.this) == 0
    error_message = "a dataset connection enables no services"
  }
}

run "billing_grants_each_role_where_doit_asks_then_connects" {
  command = plan

  variables {
    billing = {
      billing_account_id = "012345-6789AB-CDEF01"
      export_project_id  = "example-project"
      export_dataset_id  = "billing_export"
    }
  }

  override_module {
    target = module.requirements
    outputs = {
      catalog_version               = "catalog-1"
      billing_service_account_email = "billing-reader@example-doit.iam.gserviceaccount.com"
      billing_grants = [
        { role = "roles/billing.viewer", target = "billing_account" },
        { role = "roles/bigquery.dataViewer", target = "export_dataset" },
      ]
      setup = {
        projectId           = "example-project"
        serviceAccountId    = "doit-cmp"
        roleId              = "doit_cmp_role"
        permissions         = ["resourcemanager.projects.get"]
        impersonationMember = "serviceAccount:impersonator@example-doit.iam.gserviceaccount.com"
        customerBinding     = "doit-cloud-connect-owner:0000000000000000000000000000000000000000000000000000000000000000"
        enableServices      = ["cloudresourcemanager.googleapis.com", "serviceusage.googleapis.com"]
      }
    }
  }

  assert {
    condition     = google_billing_account_iam_member.doit["roles/billing.viewer"].member == "serviceAccount:billing-reader@example-doit.iam.gserviceaccount.com"
    error_message = "the billing account role must go to DoiT's billing service account"
  }

  assert {
    condition     = google_bigquery_dataset_access.billing_export["roles/bigquery.dataViewer"].dataset_id == "billing_export" && google_bigquery_dataset_access.billing_export["roles/bigquery.dataViewer"].user_by_email == "billing-reader@example-doit.iam.gserviceaccount.com"
    error_message = "the dataset role must be granted on the export dataset"
  }

  assert {
    condition     = doit_billing_gcp_account.this[0].billing_account_id == "012345-6789AB-CDEF01"
    error_message = "the billing account must be connected"
  }
}

run "billing_keeps_existing_export_access_when_told" {
  command = plan

  variables {
    billing = {
      billing_account_id  = "012345-6789AB-CDEF01"
      export_project_id   = "example-project"
      export_dataset_id   = "billing_export"
      grant_export_access = false
    }
  }

  override_module {
    target = module.requirements
    outputs = {
      catalog_version               = "catalog-1"
      billing_service_account_email = "billing-reader@example-doit.iam.gserviceaccount.com"
      billing_grants = [
        { role = "roles/billing.viewer", target = "billing_account" },
        { role = "roles/bigquery.dataViewer", target = "export_dataset" },
      ]
      setup = {
        projectId           = "example-project"
        serviceAccountId    = "doit-cmp"
        roleId              = "doit_cmp_role"
        permissions         = ["resourcemanager.projects.get"]
        impersonationMember = "serviceAccount:impersonator@example-doit.iam.gserviceaccount.com"
        customerBinding     = "doit-cloud-connect-owner:0000000000000000000000000000000000000000000000000000000000000000"
        enableServices      = ["cloudresourcemanager.googleapis.com", "serviceusage.googleapis.com"]
      }
    }
  }

  assert {
    condition     = google_billing_account_iam_member.doit["roles/billing.viewer"].member == "serviceAccount:billing-reader@example-doit.iam.gserviceaccount.com"
    error_message = "the billing account role must go to DoiT's billing service account"
  }

  assert {
    condition     = length(google_bigquery_dataset_access.billing_export) == 0
    error_message = "existing access to the export dataset must be left alone"
  }

  assert {
    condition     = doit_billing_gcp_account.this[0].billing_account_id == "012345-6789AB-CDEF01"
    error_message = "the billing account must be connected"
  }
}
