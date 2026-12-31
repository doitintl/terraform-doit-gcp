module "billing" {
  count  = var.billing == null ? 0 : 1
  source = "./modules/billing"

  billing_account_id            = var.billing.billing_account_id
  export_project_id             = var.billing.export_project_id
  export_dataset_id             = var.billing.export_dataset_id
  grant_export_access           = var.billing.grant_export_access
  detect_existing_export_access = var.billing.detect_existing_export_access
  iam_propagation_timeout       = var.iam_propagation_timeout
}
