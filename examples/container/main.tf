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

module "lambda" {
  source = "../.."

  function_name = "example-container"
  role_arn      = "arn:aws:iam::123456789012:role/example-lambda-role"
  package_type  = "Image"
  image_uri     = "123456789012.dkr.ecr.ap-northeast-1.amazonaws.com/example:latest"

  memory_size   = 1024
  timeout       = 30
  architectures = ["arm64"]

  tags = {
    Example = "container"
  }
}

output "alias_arn" {
  value = module.lambda.alias_arn
}
