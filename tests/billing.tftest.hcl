mock_provider "google" {}
mock_provider "doit" {}
mock_provider "time" {}

variables {
  billing_account_id = "012345-6789AB-CDEF01"
  export_project_id  = "example-project"
  export_dataset_id  = "billing_export"
}

run "billing_grants_each_role_where_doit_asks_then_connects" {
  command = plan

  module {
    source = "./modules/billing"
  }

  override_module {
    target = module.requirements
    outputs = {
      service_account_email = "billing-reader@example-doit.iam.gserviceaccount.com"
      grants = [
        { role = "roles/billing.viewer", target = "billing_account" },
        { role = "roles/bigquery.dataViewer", target = "export_dataset" },
      ]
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
    condition     = doit_billing_v2_gcp_account.this.billing_account_id == "012345-6789AB-CDEF01"
    error_message = "the billing account must be connected"
  }
}

run "billing_keeps_existing_export_access_when_told" {
  command = plan

  module {
    source = "./modules/billing"
  }

  variables {
    grant_export_access = false
  }

  override_module {
    target = module.requirements
    outputs = {
      service_account_email = "billing-reader@example-doit.iam.gserviceaccount.com"
      grants = [
        { role = "roles/billing.viewer", target = "billing_account" },
        { role = "roles/bigquery.dataViewer", target = "export_dataset" },
      ]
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
    condition     = doit_billing_v2_gcp_account.this.billing_account_id == "012345-6789AB-CDEF01"
    error_message = "the billing account must be connected"
  }
}
