# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## リポジトリ概要

AWS Lambda のデプロイを管理する Terraform モジュール。2 つのデプロイモードをサポートする予定:

- **zip**: ソースディレクトリからビルド・zip 化して Lambda 関数をデプロイ（`archive` プロバイダ使用）
- **container**: コンテナイメージを使った Lambda 関数のデプロイ

`examples/zip/` と `examples/container/` がそれぞれの使用例ディレクトリ。

## ツールバージョン

- Terraform: 1.14.9（`.tool-versions` 参照、`mise` で管理）
- AWS Provider: `>= 5.60.0`
- Archive Provider: `>= 2.4.0`

## よく使うコマンド

```bash
# モジュール本体の初期化
terraform init

# フォーマット
terraform fmt -recursive

# バリデーション
terraform validate

# examples での動作確認
cd examples/zip && terraform init && terraform plan
cd examples/container && terraform init && terraform plan
```

## モジュール構成

モジュールルートに以下のファイルを配置する:

| ファイル | 役割 |
|---|---|
| `terraform.tf` | `required_providers` ブロック（プロバイダ宣言） |
| `variables.tf` | 入力変数定義 |
| `main.tf` | リソース定義 |
| `outputs.tf` | 出力値定義 |

### zip モードの最低限変数セット

`function_name`, `source_dir`, `handler`, `runtime`, `role_arn` を必須変数とする。
生成した zip ファイルの出力先は `"${path.module}/.terraform/tmp/${var.function_name}.zip"` を標準とする（`.gitignore` 対象）。

### container モードの最低限変数セット

`function_name`, `image_uri`（ECR URI）, `role_arn` を必須変数とする。`source_dir` は zip モード専用のため container モードには含めない。

### outputs.tf の標準出力

モードに関わらず `function_name`, `function_arn`, `invoke_arn` の 3 値を出力する。

## モジュール設計方針

- Lambda コード（`source_dir`）はこのリポジトリ内に配置し、モジュール内でビルド・パッケージングも行う
- S3 からのアーティファクト入力は受け付けない設計
- zip モードでは `hashicorp/archive` プロバイダで zip ファイルを生成する
- `terraform.tf` の `required_version` は `">= 1.14.9"` 形式（下限制約）で記述する
