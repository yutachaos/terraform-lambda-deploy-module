# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

A Terraform module for deploying AWS Lambda functions. Two deployment modes are planned:

- **zip**: Build and zip from a source directory, then deploy as a Lambda function (uses the `archive` provider)
- **container**: Deploy a Lambda function from a container image

`examples/zip/` and `examples/container/` contain usage examples for each mode.

## Tool Versions

- Terraform: 1.14.9 (see `.tool-versions`, managed with `mise`)
- AWS Provider: `>= 5.60.0`
- Archive Provider: `>= 2.4.0`

## Common Commands

```bash
# Initialize the module
terraform init

# Format
terraform fmt -recursive

# Validate
terraform validate

# Test examples
cd examples/zip && terraform init && terraform plan
cd examples/container && terraform init && terraform plan
```

## Module Structure

Place the following files in the module root:

| File | Role |
|---|---|
| `terraform.tf` | `required_providers` block (provider declarations) |
| `variables.tf` | Input variable definitions |
| `main.tf` | Resource definitions |
| `outputs.tf` | Output value definitions |

### Minimum variable set — zip mode

Required variables: `function_name`, `source_dir`, `handler`, `runtime`, `role_arn`.
The generated zip file should be written to `"${path.module}/.terraform/tmp/${var.function_name}.zip"` (excluded from git).

### Minimum variable set — container mode

Required variables: `function_name`, `image_uri` (ECR URI), `role_arn`. Do not include `source_dir` — it is zip-mode only.

### Standard outputs

Regardless of mode, always output `function_name`, `function_arn`, and `invoke_arn`.

## Design Decisions

- Lambda source code (`source_dir`) lives inside this repository; the module handles build and packaging
- No S3 artifact inputs — the module does not accept pre-built S3 artifacts
- The `hashicorp/archive` provider generates the zip file for zip mode
- Use `">= 1.14.9"` (lower-bound constraint) for `required_version` in `terraform.tf`
