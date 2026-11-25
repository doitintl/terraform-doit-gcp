# DoiT Cloud Connect for Google Cloud

Terraform module that connects a Google Cloud organization, project or BigQuery dataset to [DoiT](https://www.doit.com/), and optionally a billing account.

It asks DoiT which permissions the selected features need, then creates in your Google Cloud:

- a service account for DoiT, in `project_id`
- a custom IAM role with those permissions, granted to the service account on the organization, project or dataset
- permission for DoiT to impersonate that service account (`roles/iam.serviceAccountTokenCreator`)

and registers the connection with DoiT. DoiT never receives a key.

## Usage

```hcl
provider "google" {}

# Reads the API key from the DOIT_API_TOKEN environment variable.
provider "doit" {}

module "doit_cloudconnect" {
  source = "github.com/doitintl/terraform-gcp-doit-cloudconnect"

  scope_kind = "gcp_project"
  project_id = "example-project"
  features   = ["core", "attribute"]
}
```

### Scopes

| `scope_kind` | Grants access to | Also required |
|---|---|---|
| `gcp_organization` | every project in the organization | `organization_id`; `project_id` hosts the service account |
| `gcp_project` | one project | |
| `gcp_dataset` | one BigQuery dataset | `dataset_id`, `service_account_id` |

### Features

`core` is always required. The features offered depend on your DoiT subscription and on the scope; the `doit_cloudconnect_gcp_requirements` data source lists them. If a feature is not offered, the plan stops and names it.

### Billing account

For customers who do not buy Google Cloud through DoiT, `billing` also connects a billing account:

```hcl
  billing = {
    billing_account_id = "012345-6789AB-CDEF01"
    export_project_id  = "example-project"
    export_dataset_id  = "billing_export"
  }
```

Before applying, enable the **detailed usage cost** export of that billing account into that dataset in the Cloud Billing console. Google offers no API for this step. The module grants DoiT's service account read access to the billing account and the dataset, then connects it. DoiT activates the connection within about 40 minutes; `billing_account_status` shows `pending` until then, and the next plan shows `active` or `failed`.

### Permissions to apply

The identity running Terraform needs to create service accounts and custom roles in `project_id`, to change the IAM policy of the organization, project or dataset being connected, and, for `billing`, to change the IAM policy of the billing account and the export dataset.

## Examples

- [basic](examples/basic): a project with the core feature
- [complete](examples/complete): an organization with BigQuery FinOps, plus a billing account

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.3 |
| doit | >= 1.14.0 |
| google | >= 6.0 |
| time | ~> 0.13 |

## Providers

| Name | Version |
| ---- | ------- |
| doit | >= 1.14.0 |
| google | >= 6.0 |
| time | ~> 0.13 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| requirements | ./modules/requirements | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [doit_billing_gcp_account.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/billing_gcp_account) | resource |
| [doit_cloudconnect_gcp_connection.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/cloudconnect_gcp_connection) | resource |
| [google_bigquery_dataset_iam_member.billing_export](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/bigquery_dataset_iam_member) | resource |
| [google_bigquery_dataset_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/bigquery_dataset_iam_member) | resource |
| [google_billing_account_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_account_iam_member) | resource |
| [google_organization_iam_custom_role.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_custom_role) | resource |
| [google_organization_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_project_iam_custom_role.dataset_project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_custom_role) | resource |
| [google_project_iam_custom_role.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_custom_role) | resource |
| [google_project_iam_member.dataset_project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_service.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_service) | resource |
| [google_service_account.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account_iam_member.doit_impersonation](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account_iam_member) | resource |
| [time_sleep.billing_iam_propagation](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |
| [time_sleep.iam_propagation](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| project_id | For gcp_project, the project to connect. For gcp_dataset, the project that holds the dataset. For gcp_organization, the project that hosts the service account DoiT impersonates. | `string` | n/a | yes |
| scope_kind | What DoiT gets access to: `gcp_organization`, `gcp_project` or `gcp_dataset`. | `string` | n/a | yes |
| bigquery_finops_location | BigQuery location of the log-sink dataset of the `bigquery-finops` feature. Null uses DoiT's default (US). | `string` | `null` | no |
| billing | Connects a billing account to DoiT, for customers who do not buy Google Cloud through DoiT. The detailed usage cost export must already be enabled into this dataset in the Cloud Billing console, because Google offers no API for it. Null connects no billing account. | ```object({ billing_account_id = string export_project_id = string export_dataset_id = string })``` | `null` | no |
| dataset_id | BigQuery dataset to connect. Required when scope_kind is gcp_dataset. | `string` | `null` | no |
| features | Cloud Connect features to enable. `core` is always required. Which other features are offered depends on your DoiT subscription and the scope; for example `attribute` is offered for projects only. | `set(string)` | ```[ "core" ]``` | no |
| iam_propagation_wait | How long to wait after the IAM changes before registering with DoiT, since Google applies IAM changes with a delay. | `string` | `"60s"` | no |
| organization_id | Numeric organization ID. Required when scope_kind is gcp_organization. | `string` | `null` | no |
| role_id | ID of the custom IAM role to create. Null uses DoiT's default. | `string` | `null` | no |
| service_account_id | Account ID (the part of the email before `@`) of the service account to create for DoiT. Required when scope_kind is gcp_dataset; otherwise DoiT's default is used. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| billing_account_status | Status of the billing account connection: `pending` until DoiT has activated it, then `active` or `failed`. Null when no billing account is connected. |
| connection_id | ID of the Cloud Connect connection |
| role_id | ID of the custom IAM role granted to the service account |
| service_account_email | Email of the service account DoiT impersonates |
<!-- END_TF_DOCS -->
