variable "function_name" {
  type        = string
  description = "Name of the Lambda function"
}

variable "source_dir" {
  type        = string
  description = "Path to the source directory to zip and deploy"
}

variable "handler" {
  type        = string
  description = "Lambda handler (e.g. index.handler)"
}

variable "runtime" {
  type        = string
  description = "Lambda runtime (e.g. python3.12, nodejs20.x)"
}

variable "role_arn" {
  type        = string
  description = "ARN of the Lambda execution role"
}

variable "subnet_ids" {
  type        = list(string)
  description = "List of subnet IDs for VPC configuration"
  default     = null
}

variable "security_group_ids" {
  type        = list(string)
  description = "List of security group IDs for VPC configuration"
  default     = null
}
