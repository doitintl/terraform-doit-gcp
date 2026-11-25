# Complete

Connects a Google Cloud organization to DoiT with the core and BigQuery FinOps features, and connects a billing account whose detailed usage cost export already writes into `billing_export_dataset_id`.

```shell
export DOIT_API_TOKEN="..."
terraform init
terraform apply \
  -var organization_id=123456789012 \
  -var project_id=example-admin-project \
  -var billing_account_id=012345-6789AB-CDEF01 \
  -var billing_export_dataset_id=billing_export
```
