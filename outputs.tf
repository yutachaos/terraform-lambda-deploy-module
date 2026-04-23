output "function_name" {
  description = "Name of the Lambda function."
  value       = aws_lambda_function.this.function_name
}

output "function_arn" {
  description = "Unqualified ARN of the Lambda function."
  value       = aws_lambda_function.this.arn
}

output "function_qualified_arn" {
  description = "ARN qualified with the published version."
  value       = aws_lambda_function.this.qualified_arn
}

output "version" {
  description = "Most recent published version of the function."
  value       = aws_lambda_function.this.version
}

output "alias_name" {
  description = "Name of the Lambda alias."
  value       = aws_lambda_alias.this.name
}

output "alias_arn" {
  description = "ARN of the Lambda alias."
  value       = aws_lambda_alias.this.arn
}

output "invoke_arn" {
  description = "Invoke ARN of the alias. Suitable for API Gateway / ALB integration."
  value       = aws_lambda_alias.this.invoke_arn
}

output "log_group_name" {
  description = "Name of the CloudWatch log group."
  value       = aws_cloudwatch_log_group.this.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group."
  value       = aws_cloudwatch_log_group.this.arn
}
