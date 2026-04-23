terraform {
  required_version = ">= 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.60"
    }
  }
}

provider "aws" {
  region = "ap-northeast-1"
}

# In real usage the role and the deployment artifact are managed elsewhere
# (e.g. CI/CD). The example hard-codes arguments just to show the module's
# surface area.
module "lambda" {
  source = "../.."

  function_name = "example-zip"
  role_arn      = "arn:aws:iam::123456789012:role/example-lambda-role"
  package_type  = "Zip"

  s3_bucket = "example-artifacts"
  s3_key    = "example-zip/v1.0.0.zip"
  handler   = "index.handler"
  runtime   = "nodejs20.x"

  environment_variables = {
    LOG_LEVEL = "info"
  }

  log_retention_in_days = 30

  tags = {
    Example = "zip"
  }
}

output "alias_arn" {
  value = module.lambda.alias_arn
}
