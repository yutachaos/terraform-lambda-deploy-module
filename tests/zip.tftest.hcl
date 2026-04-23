mock_provider "aws" {}

variables {
  function_name = "zip-test"
  role_arn      = "arn:aws:iam::123456789012:role/test"
  package_type  = "Zip"
  s3_bucket     = "test-bucket"
  s3_key        = "test.zip"
  handler       = "index.handler"
  runtime       = "nodejs20.x"

  environment_variables = {
    FOO = "bar"
  }
}

run "plan" {
  command = plan

  assert {
    condition     = aws_lambda_function.this.package_type == "Zip"
    error_message = "package_type should be Zip"
  }

  assert {
    condition     = aws_lambda_function.this.publish == true
    error_message = "publish should be true so every apply produces a new version"
  }

  assert {
    condition     = aws_lambda_function.this.s3_bucket == "test-bucket"
    error_message = "s3_bucket should be wired through"
  }

  assert {
    condition     = aws_lambda_function.this.handler == "index.handler"
    error_message = "handler should be wired through"
  }

  assert {
    condition     = aws_lambda_function.this.image_uri == null
    error_message = "image_uri should be null when package_type is Zip"
  }

  assert {
    condition     = aws_lambda_alias.this.name == "live"
    error_message = "alias_name default should be live"
  }

  assert {
    condition     = aws_cloudwatch_log_group.this.name == "/aws/lambda/zip-test"
    error_message = "log group name should follow /aws/lambda/<function_name>"
  }
}

run "plan_custom_alias" {
  command = plan

  variables {
    alias_name = "staging"
  }

  assert {
    condition     = aws_lambda_alias.this.name == "staging"
    error_message = "alias_name override should propagate"
  }
}

run "plan_missing_zip_fields_fails" {
  command = plan

  variables {
    s3_bucket = null
    s3_key    = null
    handler   = null
    runtime   = null
  }

  expect_failures = [
    aws_lambda_function.this,
  ]
}
