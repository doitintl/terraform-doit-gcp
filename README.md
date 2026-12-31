# DoiT Cloud Connect for Google Cloud

Terraform module that connects a Google Cloud organization, project or BigQuery dataset to [DoiT](https://www.doit.com/), and optionally a billing account.

It asks DoiT which permissions the selected features need, then creates in your Google Cloud:

- a service account for DoiT, in `project_id`
- a custom IAM role with those permissions, granted to the service account on the organization, project or dataset
- permission for DoiT to impersonate that service account (`roles/iam.serviceAccountTokenCreator`)

and registers the connection with DoiT. DoiT never receives a key.

DoiT refuses the registration until Google has applied the IAM changes, which takes from seconds to several minutes. The apply retries until DoiT accepts, for at most `iam_propagation_timeout` (15 minutes by default).

## Usage

```hcl
provider "google" {}

# Reads the API key from the DOIT_API_TOKEN environment variable.
provider "doit" {}

module "doit_cloudconnect" {
  source = "github.com/doitintl/terraform-doit-gcp"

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

Organizations and projects need `core`; datasets offer only dataset features. The features offered depend on your DoiT subscription and on the scope; the `doit_cloudconnect_v2_gcp_requirements` data source lists them. If a feature is not offered, the plan stops and says why.

DoiT publishes the permissions of each feature as dated policy snapshots. By default the module follows the latest snapshot, so the custom role gets new permissions on your next plan without a module upgrade. To review permission changes before they apply, set `policy_version` to a snapshot date; the role then changes only when you change that date.

### Billing account

For customers who do not buy Google Cloud through DoiT, `billing` also connects a billing account:

```hcl
  billing = {
    billing_account_id = "012345-6789AB-CDEF01"
    export_project_id  = "example-project"
    export_dataset_id  = "billing_export"
  }
```

Before applying, enable the **detailed usage cost** export of that billing account into that dataset in the Cloud Billing console. Google offers no API for this step. The module grants DoiT's service account read access to the billing account and the dataset, then connects it. DoiT activates the connection within about 40 minutes; `billing_account_status` shows `pending` until then, and the next plan shows `active` or `failed`. While the connection activates, DoiT refuses to disconnect it: removing `billing` or destroying the module in that time fails, so retry when the status is `active` or `failed`.

If DoiT already holds a `pending` or `active` connection of the same billing account and export, for example one made in the DoiT Console, the module takes it over. Removing `billing` or destroying the module then disconnects that billing account, although Terraform did not connect it.

To connect only a billing account, without a Cloud Connect connection, use the `billing` submodule on its own:

```hcl
module "doit_billing" {
  source = "github.com/doitintl/terraform-doit-gcp//modules/billing"

  billing_account_id = "012345-6789AB-CDEF01"
  export_project_id  = "example-project"
  export_dataset_id  = "billing_export"
}
```

Its outputs are `status`, `failure_reason` and `service_account_email`.

### Already connected

DoiT keeps one connection for each service account, so this module with a new service account adds a second connection to a scope that is already connected. If you connected the scope in the DoiT Console or with DoiT's setup script, move that connection to this module in one of two ways.

**Take it over.** Import the existing service account, custom role and connection, then apply. The connection keeps its ID. The module's default service account and role IDs are the setup script's (`doit-cmp`, `doit_cmp_role`); set `service_account_id` and `role_id` if yours differ.

```shell
terraform import 'module.doit_cloudconnect.google_service_account.doit' \
  projects/example-project/serviceAccounts/doit-cmp@example-project.iam.gserviceaccount.com
terraform import 'module.doit_cloudconnect.google_project_iam_custom_role.doit[0]' \
  projects/example-project/roles/doit_cmp_role
terraform import 'module.doit_cloudconnect.doit_cloudconnect_v2_gcp_connection.this' \
  google-cloud-<unique ID of the service account>
```

For an organization, the role is `google_organization_iam_custom_role.doit[0]`. Once imported, Terraform owns the role's permissions and the service account's description.

**Connect again.** Disconnect it in the Console first, then apply this module. The existing service account and role are still there: either delete them, set `service_account_id` and `role_id` to new IDs, or import them as above.

For a dataset, in both cases remove the setup script's access entry for that service account from the dataset first, since dataset access entries cannot be imported.

For a **new billing connection**, set `detect_existing_export_access = true` in `billing` or on the `billing` submodule to check the BigQuery dataset before granting access. The caller needs `bigquery.datasets.get`. Terraform leaves an existing unconditional grant for the same service account and role in place, including the BigQuery equivalent of the role (for example, `READER`). It creates and manages any missing grant. Destroy removes only grants this configuration created.

Terraform records that decision in state for each dataset, service account and role. Keep the setting unchanged after the first apply. **Do not enable detection on a grant Terraform already manages.** Doing so can classify that grant as external and plan its removal. If someone later removes an external grant, restore it outside Terraform.

Detection defaults to off. Set `grant_export_access = false` to skip both the lookup and the grant when access is managed elsewhere, including through a group or an inherited role. Dataset access entries cannot be imported.

Google keeps a deleted custom role for 7 days, and creating a role with the same ID in that time restores it with its old bindings.

### Permissions to apply

The identity running Terraform needs to enable services and create service accounts in `project_id`, to create custom roles on the organization (for `gcp_organization`) or in `project_id` (for the other scopes), and to change the IAM policy of the organization, project or dataset being connected. For billing, it needs to change the IAM policy of the billing account and the access of the export dataset.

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

## Providers

| Name | Version |
| ---- | ------- |
| doit | >= 1.14.0 |
| google | >= 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| billing | ./modules/billing | n/a |
| requirements | ./modules/requirements | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [doit_cloudconnect_v2_gcp_connection.this](https://registry.terraform.io/providers/doitintl/doit/latest/docs/resources/cloudconnect_v2_gcp_connection) | resource |
| [google_bigquery_dataset_access.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/bigquery_dataset_access) | resource |
| [google_organization_iam_custom_role.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_custom_role) | resource |
| [google_organization_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_project_iam_custom_role.dataset_project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_custom_role) | resource |
| [google_project_iam_custom_role.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_custom_role) | resource |
| [google_project_iam_member.dataset_project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_service.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_service) | resource |
| [google_service_account.doit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account_iam_member.doit_impersonation](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| project_id | For gcp_project, the project to connect. For gcp_dataset, the project that holds the dataset. For gcp_organization, the project that hosts the service account DoiT impersonates. | `string` | n/a | yes |
| scope_kind | What DoiT gets access to: `gcp_organization`, `gcp_project` or `gcp_dataset`. | `string` | n/a | yes |
| bigquery_finops_location | BigQuery location of the log-sink dataset of the `bigquery-finops` feature. Null uses DoiT's default (US). | `string` | `null` | no |
| billing | Connects a billing account to DoiT, for customers who do not buy Google Cloud through DoiT. The detailed usage cost export must already be enabled into this dataset in the Cloud Billing console, because Google offers no API for it. For new connections, set detect_existing_export_access to true to leave existing direct dataset grants in place. Keep that setting unchanged after the first apply. Set grant_export_access to false to skip both the check and the dataset grant. A connection of the same billing account and export that DoiT already holds is taken over, and removing `billing` then disconnects it. Null connects no billing account. | ```object({ billing_account_id = string export_project_id = string export_dataset_id = string grant_export_access = optional(bool, true) detect_existing_export_access = optional(bool, false) })``` | `null` | no |
| dataset_id | BigQuery dataset to connect. Required when scope_kind is gcp_dataset. | `string` | `null` | no |
| features | Cloud Connect features to enable. Organizations and projects need `core`; datasets offer only dataset features. Which features are offered depends on your DoiT subscription and the scope; for example `attribute` is offered for projects only. | `set(string)` | ```[ "core" ]``` | no |
| iam_propagation_timeout | How long to keep retrying the registration with DoiT while Google applies the IAM changes. DoiT refuses a registration until then, which Google documents as typically 2 minutes and sometimes 7 or more. | `string` | `"15m"` | no |
| organization_id | Numeric organization ID. Required when scope_kind is gcp_organization. | `string` | `null` | no |
| policy_version | Policy snapshot (`YYYY-MM-DD`) that fixes the permissions of the custom role. Null follows DoiT's latest snapshot, so a new snapshot that adds permissions changes the role on your next plan. | `string` | `null` | no |
| role_id | ID of the custom IAM role to create. Null uses DoiT's default. | `string` | `null` | no |
| service_account_id | Account ID (the part of the email before `@`) of the service account to create for DoiT. Required when scope_kind is gcp_dataset; otherwise DoiT's default is used. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| billing_account_failure_reason | Why DoiT could not activate the billing account connection, when billing_account_status is `failed` |
| billing_account_status | Status of the billing account connection: `pending` until DoiT has activated it, then `active` or `failed`. Null when no billing account is connected. |
| connection_id | ID of the Cloud Connect connection |
| role_id | ID of the custom IAM role granted to the service account |
| service_account_email | Email of the service account DoiT impersonates |
<!-- END_TF_DOCS -->
