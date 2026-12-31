mock_provider "google" {}
mock_provider "doit" {}

variables {
  billing_account_id            = "012345-6789AB-CDEF01"
  export_project_id             = "example-project"
  export_dataset_id             = "billing_export"
  detect_existing_export_access = true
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

override_data {
  target = data.google_bigquery_dataset.export
  values = {
    access = [{ role = "READER", user_by_email = "billing-reader@example-doit.iam.gserviceaccount.com" }]
  }
}

run "leave_an_existing_reader_unmanaged" {
  module {
    source = "./modules/billing"
  }

  assert {
    condition     = length(google_bigquery_dataset_access.billing_export) == 0 && length(google_billing_account_iam_member.doit) == 1
    error_message = "An external reader must keep its grant, and billing IAM must still be configured."
  }
}

run "grant_access_on_a_different_dataset" {
  module {
    source = "./modules/billing"
  }

  variables {
    export_dataset_id = "another_export"
  }

  override_data {
    target = data.google_bigquery_dataset.export
    values = {
      access = [
        { view = [{ project_id = "example-project", dataset_id = "reports", table_id = "report" }] },
        { role = "READER", user_by_email = "billing-reader@example-doit.iam.gserviceaccount.com", condition = [{ title = "temporary", expression = "false" }] },
        { role = "READER", user_by_email = "other@example-doit.iam.gserviceaccount.com" },
        { role = "roles/bigquery.metadataViewer", user_by_email = "billing-reader@example-doit.iam.gserviceaccount.com" },
      ]
    }
  }

  assert {
    condition     = google_bigquery_dataset_access.billing_export["roles/bigquery.dataViewer"].dataset_id == "another_export"
    error_message = "A different principal or role must not suppress the required grant."
  }
}

run "keep_managing_our_grant_when_it_appears_in_the_acl" {
  command = plan
  module {
    source = "./modules/billing"
  }

  variables {
    export_dataset_id = "another_export"
  }

  assert {
    condition     = length(google_bigquery_dataset_access.billing_export) == 1
    error_message = "The next plan must not drop the grant we just created."
  }
}

run "explicit_opt_out_skips_lookup_and_grant" {
  command = plan
  module {
    source = "./modules/billing"
  }

  variables {
    grant_export_access = false
  }

  assert {
    condition     = length(data.google_bigquery_dataset.export) == 0 && length(google_bigquery_dataset_access.billing_export) == 0
    error_message = "An explicit opt-out must skip the dataset entirely."
  }
}
