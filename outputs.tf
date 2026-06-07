output "function_name" {
  value       = aws_lambda_function.this.function_name
  description = "Name of the Lambda function"
}

output "function_arn" {
  value       = aws_lambda_function.this.arn
  description = "ARN of the Lambda function"
}

output "invoke_arn" {
  value       = aws_lambda_function.this.invoke_arn
  description = "Invoke ARN of the Lambda function (used for API Gateway integration)"
}
