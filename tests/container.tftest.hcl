mock_provider "aws" {}

variables {
  function_name = "container-test"
  role_arn      = "arn:aws:iam::123456789012:role/test"
  package_type  = "Image"
  image_uri     = "123456789012.dkr.ecr.ap-northeast-1.amazonaws.com/test:latest"
}

run "plan" {
  command = plan

  assert {
    condition     = aws_lambda_function.this.package_type == "Image"
    error_message = "package_type should be Image"
  }

  assert {
    condition     = aws_lambda_function.this.image_uri == "123456789012.dkr.ecr.ap-northeast-1.amazonaws.com/test:latest"
    error_message = "image_uri should be wired through"
  }

  assert {
    condition     = aws_lambda_function.this.handler == null
    error_message = "handler should be null when package_type is Image"
  }

  assert {
    condition     = aws_lambda_function.this.filename == null
    error_message = "filename should be null when package_type is Image"
  }

  assert {
    condition     = aws_lambda_function.this.publish == true
    error_message = "publish should be true"
  }

  assert {
    condition     = length(data.archive_file.this) == 0
    error_message = "archive_file should not be created for Image package type"
  }

  assert {
    condition     = aws_cloudwatch_log_group.this.name == "/aws/lambda/container-test"
    error_message = "log group name should follow /aws/lambda/<function_name>"
  }
}

run "plan_missing_image_uri_fails" {
  command = plan

  variables {
    image_uri = null
  }

  expect_failures = [
    aws_lambda_function.this,
  ]
}
