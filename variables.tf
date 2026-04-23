###############################################################################
# Required
###############################################################################

variable "function_name" {
  description = "Name of the Lambda function."
  type        = string
}

variable "role_arn" {
  description = "ARN of the IAM role that the Lambda function assumes. The module does not create the role itself."
  type        = string
}

variable "package_type" {
  description = "Deployment package type. Either `Zip` or `Image`."
  type        = string

  validation {
    condition     = contains(["Zip", "Image"], var.package_type)
    error_message = "package_type must be either \"Zip\" or \"Image\"."
  }
}

###############################################################################
# Zip package (required when package_type == "Zip")
#
# Source code lives inside the Terraform repository under `source_dir`. The
# module builds (optional `build_command`), zips, hashes, and uploads the
# package straight to Lambda — no S3 artifact bucket is involved.
###############################################################################

variable "source_dir" {
  description = "Local directory containing the Lambda source code. Relative to the terraform working directory, or absolute. Required when package_type is `Zip`."
  type        = string
  default     = null
}

variable "build_command" {
  description = "Optional shell command run in `source_dir` before the zip is built (e.g. `npm ci && npm run build`). Null to skip."
  type        = string
  default     = null
}

variable "build_triggers" {
  description = "Map of values that, when changed, re-run `build_command`. The default `{ source_dir = var.source_dir }` only triggers on path changes — pass file hashes (e.g. `{ lock = filemd5(\"path/to/package-lock.json\") }`) to rebuild when source files actually change. See the README \"Rebuilding on source changes\" section."
  type        = map(string)
  default     = null
}

variable "handler" {
  description = "Lambda function handler. Required when package_type is `Zip`."
  type        = string
  default     = null
}

variable "runtime" {
  description = "Lambda runtime identifier (e.g. `python3.12`, `nodejs20.x`). Required when package_type is `Zip`."
  type        = string
  default     = null
}

variable "layers" {
  description = "List of Lambda Layer ARNs to attach. Only applicable to zip packages."
  type        = list(string)
  default     = []
}

variable "build_output_path" {
  description = "Path where the generated zip is written. Defaults to a file under the module's working directory."
  type        = string
  default     = null
}

variable "source_dir_excludes" {
  description = "Glob patterns (relative to `source_dir`) excluded from the zip archive (e.g. `[\"node_modules/**/test/**\", \"**/*.md\"]`)."
  type        = list(string)
  default     = []
}

###############################################################################
# Container image (required when package_type == "Image")
###############################################################################

variable "image_uri" {
  description = "ECR image URI. Required when package_type is `Image`."
  type        = string
  default     = null
}

###############################################################################
# Common optional
###############################################################################

variable "description" {
  description = "Description of the Lambda function."
  type        = string
  default     = null
}

variable "memory_size" {
  description = "Memory in MB allocated to the function."
  type        = number
  default     = 128
}

variable "timeout" {
  description = "Function timeout in seconds."
  type        = number
  default     = 3
}

variable "architectures" {
  description = "Instruction set architectures for the function. Valid values: `x86_64`, `arm64`."
  type        = list(string)
  default     = ["x86_64"]

  validation {
    condition     = length(var.architectures) == 1 && contains(["x86_64", "arm64"], var.architectures[0])
    error_message = "architectures must contain exactly one of [\"x86_64\"] or [\"arm64\"]."
  }
}

variable "environment_variables" {
  description = "Map of environment variables exposed to the function."
  type        = map(string)
  default     = {}
}

variable "vpc_config" {
  description = "VPC configuration. Set to null to disable VPC attachment."
  type = object({
    subnet_ids         = list(string)
    security_group_ids = list(string)
  })
  default = null
}

variable "tracing_mode" {
  description = "X-Ray tracing mode. One of `Active`, `PassThrough`, or null to disable."
  type        = string
  default     = null

  validation {
    condition     = var.tracing_mode == null || contains(["Active", "PassThrough"], coalesce(var.tracing_mode, "Active"))
    error_message = "tracing_mode must be null, \"Active\", or \"PassThrough\"."
  }
}

variable "kms_key_arn" {
  description = "KMS key ARN used to encrypt environment variables at rest."
  type        = string
  default     = null
}

variable "ephemeral_storage_size" {
  description = "Size in MB of ephemeral storage (/tmp). Valid range: 512 - 10240. Null to use the AWS default (512)."
  type        = number
  default     = null

  validation {
    condition     = var.ephemeral_storage_size == null || (var.ephemeral_storage_size >= 512 && var.ephemeral_storage_size <= 10240)
    error_message = "ephemeral_storage_size must be between 512 and 10240."
  }
}

variable "dead_letter_target_arn" {
  description = "ARN of an SQS queue or SNS topic to receive payloads of failed async invocations. Null to disable. For per-alias destinations (richer than this legacy DLQ), use `aws_lambda_function_event_invoke_config` in the caller with this module's `alias_arn` output."
  type        = string
  default     = null
}

variable "reserved_concurrent_executions" {
  description = "Reserved concurrent executions. Null means unreserved (account default). Set to 0 to disable the function."
  type        = number
  default     = null
}

variable "provisioned_concurrent_executions" {
  description = "Provisioned concurrent executions attached to the alias. Null to disable."
  type        = number
  default     = null
}

variable "tags" {
  description = "Tags applied to all module-created resources."
  type        = map(string)
  default     = {}
}

###############################################################################
# Alias
###############################################################################

variable "alias_name" {
  description = "Name of the Lambda alias that points at the published version."
  type        = string
  default     = "live"
}

variable "alias_description" {
  description = "Description of the Lambda alias."
  type        = string
  default     = null
}

###############################################################################
# Log group
###############################################################################

variable "log_retention_in_days" {
  description = "Retention period for the Lambda CloudWatch log group."
  type        = number
  default     = 14
}

variable "log_kms_key_id" {
  description = "KMS key ID used to encrypt the CloudWatch log group."
  type        = string
  default     = null
}
