###############################################################################
# Locals
###############################################################################

locals {
  is_zip   = var.package_type == "Zip"
  is_image = var.package_type == "Image"

  # Default the build-trigger fingerprint to the resolved source_dir so that
  # switching directories re-runs the build, but still allow callers to pass
  # richer triggers (e.g. file hashes) via var.build_triggers.
  default_build_triggers = local.is_zip && var.source_dir != null ? {
    source_dir = var.source_dir
  } : {}

  effective_build_triggers = var.build_triggers != null ? var.build_triggers : local.default_build_triggers

  zip_output_path = coalesce(
    var.build_output_path,
    "${path.module}/.terraform/tmp/${var.function_name}.zip"
  )
}

###############################################################################
# Build step (optional) — runs `build_command` inside `source_dir` before
# the archive is packaged. Uses terraform_data so that triggers_replace can
# drive re-execution when source files change.
###############################################################################

resource "terraform_data" "build" {
  count = local.is_zip && var.build_command != null ? 1 : 0

  triggers_replace = local.effective_build_triggers

  provisioner "local-exec" {
    command     = var.build_command
    working_dir = var.source_dir
  }
}

###############################################################################
# Package the source directory into a zip on the local filesystem. We use
# `depends_on` so that the build step (if any) completes before the archive
# is read — otherwise archive_file would read stale contents at plan time.
###############################################################################

data "archive_file" "this" {
  # Gate on `source_dir != null` so that the precondition on
  # aws_lambda_function surfaces the missing-field error instead of this data
  # source failing first with a cryptic archive-provider message.
  count = local.is_zip && var.source_dir != null ? 1 : 0

  type        = "zip"
  source_dir  = var.source_dir
  output_path = local.zip_output_path
  excludes    = length(var.source_dir_excludes) > 0 ? var.source_dir_excludes : null

  depends_on = [terraform_data.build]
}

###############################################################################
# CloudWatch Log Group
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

  # zip — fed directly from the module-built archive. Guarded so that the
  # aws_lambda_function precondition can report a clean error when source_dir
  # is null, instead of a tuple-index failure here.
  filename         = local.is_zip && length(data.archive_file.this) > 0 ? data.archive_file.this[0].output_path : null
  source_code_hash = local.is_zip && length(data.archive_file.this) > 0 ? data.archive_file.this[0].output_base64sha256 : null
  handler          = local.is_zip ? var.handler : null
  runtime          = local.is_zip ? var.runtime : null
  layers           = local.is_zip ? var.layers : null

  # image
  image_uri = local.is_image ? var.image_uri : null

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

  dynamic "dead_letter_config" {
    for_each = var.dead_letter_target_arn != null ? [var.dead_letter_target_arn] : []
    content {
      target_arn = dead_letter_config.value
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
        !local.is_zip
        ) || (
        var.source_dir != null &&
        var.handler != null &&
        var.runtime != null
      )
      error_message = "When package_type is \"Zip\", source_dir, handler, and runtime are all required."
    }

    precondition {
      condition     = !local.is_image || var.image_uri != null
      error_message = "When package_type is \"Image\", image_uri is required."
    }
  }
}

###############################################################################
# Lambda Alias — always pinned to the latest published version.
###############################################################################

resource "aws_lambda_alias" "this" {
  name             = var.alias_name
  description      = var.alias_description
  function_name    = aws_lambda_function.this.function_name
  function_version = aws_lambda_function.this.version
}

###############################################################################
# Provisioned Concurrency (optional) attached to the alias.
###############################################################################

resource "aws_lambda_provisioned_concurrency_config" "this" {
  count = var.provisioned_concurrent_executions != null ? 1 : 0

  function_name                     = aws_lambda_function.this.function_name
  qualifier                         = aws_lambda_alias.this.name
  provisioned_concurrent_executions = var.provisioned_concurrent_executions
}
