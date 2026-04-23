# terraform-lambda-deploy-module

A Terraform module focused on **Lambda deploy and package management** with the function's source code colocated in the Terraform repository. It intentionally stays out of:

- Event source / trigger wiring (API Gateway, SQS, EventBridge, …) — compose those in the caller
- IAM role creation — pass in an existing `role_arn`

What it does manage:

- Optional build step (`build_command` run in `source_dir`)
- Zip packaging via `archive_file` — the bytes are uploaded straight to Lambda (no S3 artifact bucket)
- `aws_lambda_function` (zip from local source, or container image via `image_uri`)
- `aws_lambda_alias` pointed at the most recently published version
- `aws_cloudwatch_log_group` with configurable retention / KMS
- Optional `aws_lambda_provisioned_concurrency_config` attached to the alias

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.14 |
| aws provider | >= 5.60 |
| archive provider | >= 2.4 |

## Usage

### Zip (source in the repo)

Place your Lambda source under the repo (e.g. `lambdas/my-api/`) and point `source_dir` at it:

```hcl
module "lambda" {
  source = "github.com/yutachaos/terraform-lambda-deploy-module"

  function_name = "my-api"
  role_arn      = aws_iam_role.lambda.arn
  package_type  = "Zip"

  source_dir    = "${path.module}/lambdas/my-api"
  build_command = "npm ci --omit=dev"   # optional
  handler       = "index.handler"
  runtime       = "nodejs20.x"

  environment_variables = {
    LOG_LEVEL = "info"
  }

  tags = {
    Service = "my-api"
  }
}
```

The module will:

1. Run `build_command` inside `source_dir` (via `terraform_data` + `local-exec`) when any of `build_triggers` changes. If `build_triggers` is null, the default trigger is the `source_dir` path.
2. Zip the directory using the `archive` provider.
3. Pass `filename` + `source_code_hash` to the Lambda function — changes to source contents automatically roll a new version.

### Container image (from ECR)

```hcl
module "lambda" {
  source = "github.com/yutachaos/terraform-lambda-deploy-module"

  function_name = "my-worker"
  role_arn      = aws_iam_role.lambda.arn
  package_type  = "Image"
  image_uri     = "123456789012.dkr.ecr.ap-northeast-1.amazonaws.com/my-worker:v1.2.3"

  memory_size = 1024
  timeout     = 30
}
```

Container builds (`docker build` / `docker push`) are **not** performed by this module — keep them in your CI and pass the resulting tag via `image_uri`.

## Inputs

### Required

| Name | Type | Description |
|---|---|---|
| `function_name` | string | Name of the Lambda function. |
| `role_arn` | string | Existing IAM role ARN for the function. |
| `package_type` | string | `"Zip"` or `"Image"`. |

### Zip package (required when `package_type = "Zip"`)

| Name | Type | Default | Description |
|---|---|---|---|
| `source_dir` | string | `null` | Directory containing Lambda source. |
| `handler` | string | `null` | Function handler. |
| `runtime` | string | `null` | Runtime (e.g. `python3.12`). |
| `build_command` | string | `null` | Shell command run in `source_dir` before zipping. |
| `build_triggers` | map(string) | `null` | Triggers that cause the build step to re-run. Defaults to `{ source_dir = var.source_dir }`. |
| `build_output_path` | string | `null` | Override the zip output path. |
| `layers` | list(string) | `[]` | Layer ARNs. |
| `source_dir_excludes` | list(string) | `[]` | Glob patterns (relative to `source_dir`) excluded from the zip (e.g. `["node_modules/**/test/**", "**/*.md"]`). |

### Container image (required when `package_type = "Image"`)

| Name | Type | Default | Description |
|---|---|---|---|
| `image_uri` | string | `null` | ECR image URI. |

### Common

| Name | Type | Default | Description |
|---|---|---|---|
| `description` | string | `null` | |
| `memory_size` | number | `128` | |
| `timeout` | number | `3` | |
| `architectures` | list(string) | `["x86_64"]` | `["x86_64"]` or `["arm64"]`. |
| `environment_variables` | map(string) | `{}` | |
| `vpc_config` | object | `null` | `{ subnet_ids, security_group_ids }` |
| `tracing_mode` | string | `null` | `"Active"` / `"PassThrough"` / `null`. |
| `kms_key_arn` | string | `null` | Env-var encryption key. |
| `ephemeral_storage_size` | number | `null` | 512 – 10240 MB. |
| `dead_letter_target_arn` | string | `null` | SQS queue / SNS topic ARN for failed async invocation payloads. |
| `reserved_concurrent_executions` | number | `null` | |
| `provisioned_concurrent_executions` | number | `null` | Attached to the alias. |
| `tags` | map(string) | `{}` | |

### Alias

| Name | Type | Default | Description |
|---|---|---|---|
| `alias_name` | string | `"live"` | |
| `alias_description` | string | `null` | |

### Log group

| Name | Type | Default | Description |
|---|---|---|---|
| `log_retention_in_days` | number | `14` | |
| `log_kms_key_id` | string | `null` | |

## Outputs

| Name | Description |
|---|---|
| `function_name` | Function name. |
| `function_arn` | Unqualified function ARN. |
| `function_qualified_arn` | Version-qualified ARN. |
| `version` | Latest published version. |
| `alias_name` | Alias name. |
| `alias_arn` | Alias ARN (use this for permissions / triggers). |
| `invoke_arn` | Invoke ARN of the alias. |
| `log_group_name` | CloudWatch log group name. |
| `log_group_arn` | CloudWatch log group ARN. |

## Rebuilding on source changes

`build_command` runs inside a `terraform_data` resource, so Terraform re-executes it only when `build_triggers` changes. The **default** triggers are `{ source_dir = var.source_dir }` — i.e. only the directory *path string*. Editing files inside `source_dir` will **not** automatically re-run the build.

For build steps that need to react to actual file changes (e.g. `npm ci` when `package-lock.json` changes, `pip install` when `requirements.txt` changes), pass explicit `build_triggers`:

```hcl
module "lambda" {
  # ...
  source_dir    = "${path.module}/lambdas/api"
  build_command = "npm ci --omit=dev"

  build_triggers = {
    package_lock = filemd5("${path.module}/lambdas/api/package-lock.json")
    # add any other files whose change should force a rebuild:
    # src_hash = sha1(join("", [for f in fileset("${path.module}/lambdas/api/src", "**") : filemd5("${path.module}/lambdas/api/src/${f}")]))
  }
}
```

Note: `archive_file` always re-reads `source_dir` on each plan, so changes to already-built source files *do* roll a new Lambda version (via `source_code_hash`). `build_triggers` only gates the build step itself.

## Migrating existing Lambdas (import)

All resources the module creates use the label `this`, so import addresses are predictable:

| Resource | Address | Import ID |
|---|---|---|
| Function | `module.<name>.aws_lambda_function.this` | function name (e.g. `legacy-api`) |
| Alias | `module.<name>.aws_lambda_alias.this` | `<function_name>/<alias_name>` (e.g. `legacy-api/prod`) |
| Log group | `module.<name>.aws_cloudwatch_log_group.this` | log group name (e.g. `/aws/lambda/legacy-api`) |
| Provisioned concurrency (only if set) | `module.<name>.aws_lambda_provisioned_concurrency_config.this[0]` | `<function_name>,<alias_name>` |

Example `import` blocks (Terraform 1.5+ syntax):

```hcl
import {
  to = module.legacy_api.aws_lambda_function.this
  id = "legacy-api"
}

import {
  to = module.legacy_api.aws_lambda_alias.this
  id = "legacy-api/prod"
}

import {
  to = module.legacy_api.aws_cloudwatch_log_group.this
  id = "/aws/lambda/legacy-api"
}
```

Set `alias_name` on the module call to match the existing alias name (default is `live`).

## Notes

- The archive is written to `${path.module}/.terraform/tmp/<function_name>.zip` by default; override with `build_output_path` if needed.
- `terraform plan` may show a "data not known" notice for the archive on the very first run when `build_command` is set — this is expected because the archive is read after the build step has executed.
- The module does not configure the `aws` provider — callers pass a configured provider (region, credentials) from their own root module.

## Testing

```sh
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
```

`terraform test` uses `mock_provider "aws"` so no AWS credentials are required. The zip tests use the fixture under `tests/fixtures/hello`.
