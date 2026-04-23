###############################################################################
# CloudWatch Log Group
#
# Created up-front so that retention / KMS settings apply even to the very
# first invocation. Lambda auto-creates this group otherwise (without
# retention), which leaves logs accumulating forever.
###############################################################################

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_in_days
  kms_key_id        = var.log_kms_key_id
  tags              = var.tags
}

###############################################################################
# Lambda Function
###############################################################################

resource "aws_lambda_function" "this" {
  function_name = var.function_name
  role          = var.role_arn
  description   = var.description
  package_type  = var.package_type
  publish       = true

  # zip
  s3_bucket         = var.package_type == "Zip" ? var.s3_bucket : null
  s3_key            = var.package_type == "Zip" ? var.s3_key : null
  s3_object_version = var.package_type == "Zip" ? var.s3_object_version : null
  handler           = var.package_type == "Zip" ? var.handler : null
  runtime           = var.package_type == "Zip" ? var.runtime : null
  layers            = var.package_type == "Zip" ? var.layers : null

  # image
  image_uri = var.package_type == "Image" ? var.image_uri : null

  memory_size                    = var.memory_size
  timeout                        = var.timeout
  architectures                  = var.architectures
  kms_key_arn                    = var.kms_key_arn
  reserved_concurrent_executions = var.reserved_concurrent_executions != null ? var.reserved_concurrent_executions : -1

  tags = var.tags

  dynamic "environment" {
    for_each = length(var.environment_variables) > 0 ? [1] : []
    content {
      variables = var.environment_variables
    }
  }

  dynamic "vpc_config" {
    for_each = var.vpc_config != null ? [var.vpc_config] : []
    content {
      subnet_ids         = vpc_config.value.subnet_ids
      security_group_ids = vpc_config.value.security_group_ids
    }
  }

  dynamic "tracing_config" {
    for_each = var.tracing_mode != null ? [var.tracing_mode] : []
    content {
      mode = tracing_config.value
    }
  }

  dynamic "ephemeral_storage" {
    for_each = var.ephemeral_storage_size != null ? [var.ephemeral_storage_size] : []
    content {
      size = ephemeral_storage.value
    }
  }

  depends_on = [aws_cloudwatch_log_group.this]

  lifecycle {
    precondition {
      condition = (
        var.package_type != "Zip"
        ) || (
        var.s3_bucket != null &&
        var.s3_key != null &&
        var.handler != null &&
        var.runtime != null
      )
      error_message = "When package_type is \"Zip\", s3_bucket, s3_key, handler, and runtime are all required."
    }

    precondition {
      condition     = var.package_type != "Image" || var.image_uri != null
      error_message = "When package_type is \"Image\", image_uri is required."
    }
  }
}

###############################################################################
# Lambda Alias
#
# Always pinned to the latest published version of the function. Users point
# their triggers (API Gateway, EventBridge, etc.) at this alias so traffic is
# swung atomically when a new version is published.
###############################################################################

resource "aws_lambda_alias" "this" {
  name             = var.alias_name
  description      = var.alias_description
  function_name    = aws_lambda_function.this.function_name
  function_version = aws_lambda_function.this.version
}

###############################################################################
# Provisioned Concurrency (optional, attached to the alias)
###############################################################################

resource "aws_lambda_provisioned_concurrency_config" "this" {
  count = var.provisioned_concurrent_executions != null ? 1 : 0

  function_name                     = aws_lambda_function.this.function_name
  qualifier                         = aws_lambda_alias.this.name
  provisioned_concurrent_executions = var.provisioned_concurrent_executions
}
