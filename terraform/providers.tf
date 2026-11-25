# Floci 向けの AWS プロバイダ設定
# 参考: https://floci.io/floci/getting-started/terraform/

provider "aws" {
  region = var.region

  # Floci 用のダミー認証情報。
  # ここで明示しておくと、手元に本物の ~/.aws/credentials や
  # 環境変数 AWS_ACCESS_KEY_ID があっても、そちらは使われない。
  # = 間違って本物の AWS を触らないための保険。
  access_key = "test"
  secret_key = "test"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  # Terraform で使うサービスは「全部」ここに列挙する必要がある。
  # 書き忘れたサービスは本物の AWS に飛ぼうとして失敗する。
  endpoints {
    dynamodb = var.floci_endpoint
    iam      = var.floci_endpoint
    s3       = var.floci_endpoint
    sts      = var.floci_endpoint
  }
}
