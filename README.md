# terraform-lambda-deploy-module

A Terraform module focused on **Lambda deploy and package management**. It intentionally stays out of:

- Event source / trigger wiring (API Gateway, SQS, EventBridge, …) — compose those in the caller
- IAM role creation — pass in an existing `role_arn`

What it does manage:

- `aws_lambda_function` (zip from S3, or container image from ECR)
- `aws_lambda_alias` pointed at the most recently published version
- `aws_cloudwatch_log_group` with configurable retention / KMS
- Optional `aws_lambda_provisioned_concurrency_config` attached to the alias

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.14 |
| aws provider | >= 5.60 |

## Usage

### Zip (from S3)

```hcl
module "lambda" {
  source = "github.com/yutachaos/terraform-lambda-deploy-module"

  function_name = "my-api"
  role_arn      = aws_iam_role.lambda.arn
  package_type  = "Zip"

  s3_bucket         = "my-artifacts-bucket"
  s3_key            = "my-api/v1.2.3.zip"
  s3_object_version = "abc123"
  handler           = "index.handler"
  runtime           = "nodejs20.x"

  environment_variables = {
    LOG_LEVEL = "info"
  }

  tags = {
    Service = "my-api"
  }
}
```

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
| `s3_bucket` | string | `null` | S3 bucket for the deployment zip. |
| `s3_key` | string | `null` | S3 key for the deployment zip. |
| `s3_object_version` | string | `null` | Optional S3 object version. |
| `handler` | string | `null` | Function handler. |
| `runtime` | string | `null` | Runtime (e.g. `python3.12`). |
| `layers` | list(string) | `[]` | Layer ARNs. |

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

## Testing

```sh
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
```

`terraform test` uses `mock_provider "aws"` so no AWS credentials are required.
