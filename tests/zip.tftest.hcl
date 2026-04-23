mock_provider "aws" {}

variables {
  function_name = "zip-test"
  role_arn      = "arn:aws:iam::123456789012:role/test"
  package_type  = "Zip"
  source_dir    = "./tests/fixtures/hello"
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
    condition     = aws_lambda_function.this.handler == "index.handler"
    error_message = "handler should be wired through"
  }

  assert {
    condition     = aws_lambda_function.this.image_uri == null
    error_message = "image_uri should be null when package_type is Zip"
  }

  assert {
    condition     = aws_lambda_function.this.filename != null
    error_message = "filename should be populated from archive_file output"
  }

  assert {
    condition     = aws_lambda_function.this.source_code_hash != null && aws_lambda_function.this.source_code_hash != ""
    error_message = "source_code_hash should track the archive contents"
  }

  assert {
    condition     = aws_lambda_alias.this.name == "live"
    error_message = "alias_name default should be live"
  }

  assert {
    condition     = aws_cloudwatch_log_group.this.name == "/aws/lambda/zip-test"
    error_message = "log group name should follow /aws/lambda/<function_name>"
  }

  assert {
    condition     = length(terraform_data.build) == 0
    error_message = "build step should not be created when build_command is null"
  }
}

run "plan_with_build_command" {
  command = plan

  variables {
    build_command = "echo building"
  }

  assert {
    condition     = length(terraform_data.build) == 1
    error_message = "build step should be created when build_command is provided"
  }
}

run "plan_with_excludes_and_dlq" {
  command = plan

  variables {
    source_dir_excludes    = ["**/*.md", "node_modules/**/test/**"]
    dead_letter_target_arn = "arn:aws:sqs:ap-northeast-1:123456789012:dlq"
  }

  assert {
    condition     = data.archive_file.this[0].excludes == toset(["**/*.md", "node_modules/**/test/**"])
    error_message = "source_dir_excludes should propagate to archive_file.excludes"
  }

  assert {
    condition     = length(aws_lambda_function.this.dead_letter_config) == 1 && aws_lambda_function.this.dead_letter_config[0].target_arn == "arn:aws:sqs:ap-northeast-1:123456789012:dlq"
    error_message = "dead_letter_target_arn should populate dead_letter_config.target_arn"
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
    source_dir = null
    handler    = null
    runtime    = null
  }

  expect_failures = [
    aws_lambda_function.this,
  ]
}
