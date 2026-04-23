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

# Lambda source lives under ./src inside this repository. The module will
# (optionally) run `build_command` in that directory, zip it, hash it, and
# upload the bytes straight to Lambda — no S3 artifact bucket involved.
module "lambda" {
  source = "../.."

  function_name = "example-zip"
  role_arn      = "arn:aws:iam::123456789012:role/example-lambda-role"
  package_type  = "Zip"

  source_dir    = "${path.module}/src"
  build_command = "npm ci --omit=dev"
  handler       = "index.handler"
  runtime       = "nodejs20.x"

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
