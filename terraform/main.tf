###############################################################################
# 題材: 「アプリが S3 と DynamoDB を使う」構成と、そのための最小権限 IAM ロール
#
#   - S3 バケット（バージョニング・暗号化・パブリックアクセスブロック付き）
#   - DynamoDB テーブル
#   - ECS タスクロール + 最小権限ポリシー（Resource = "*" を使わない）
###############################################################################

data "aws_caller_identity" "current" {}

locals {
  account_id  = data.aws_caller_identity.current.account_id
  name_prefix = "${var.project}-${var.env}"
  bucket_name = "${local.name_prefix}-app-data-${local.account_id}"
  s3_prefix   = "data"
}

# -----------------------------------------------------------------------------
# S3
# -----------------------------------------------------------------------------

resource "aws_s3_bucket" "app" {
  bucket = local.bucket_name

  # 練習用。中身が入っていても destroy で消せるようにする（本番では付けない）
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = aws_s3_bucket.app.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "app" {
  bucket = aws_s3_bucket.app.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------------
# DynamoDB
# -----------------------------------------------------------------------------

resource "aws_dynamodb_table" "items" {
  name         = "${local.name_prefix}-items"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }
}

# -----------------------------------------------------------------------------
# IAM: ECS タスクロール（コンテナ内のアプリが使う権限）
# -----------------------------------------------------------------------------

# 信頼ポリシー: ECS タスクだけがこのロールを引き受けられる
data "aws_iam_policy_document" "ecs_tasks_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    # 混乱した代理人問題（confused deputy）対策
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "app_task" {
  name               = "${local.name_prefix}-app-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

# 許可ポリシー: Resource = "*" を一切使わない
data "aws_iam_policy_document" "app_task" {
  # S3 オブジェクト操作 -> Resource は「バケット ARN + /プレフィックス/*」
  statement {
    sid    = "S3Objects"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]

    resources = ["${aws_s3_bucket.app.arn}/${local.s3_prefix}/*"]

    # 同名バケットのすり替え対策: 自アカウントのバケットに限定
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceAccount"
      values   = [local.account_id]
    }
  }

  # 一覧取得 -> Resource は「バケット ARN」（/* を付けない）+ prefix 条件
  statement {
    sid       = "S3ListPrefixOnly"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.app.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${local.s3_prefix}/*"]
    }
  }

  # DynamoDB -> このテーブルだけ、データ操作だけ（テーブル削除などは不可）
  statement {
    sid    = "DynamoDBItems"
    effect = "Allow"

    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:Query",
    ]

    resources = [aws_dynamodb_table.items.arn]
  }
}

resource "aws_iam_policy" "app_task" {
  name = "${local.name_prefix}-app-task-policy"

  # IAM の description は ASCII 程度の文字しか使えない（日本語は本物の AWS でエラー）
  description = "App task: S3 prefix and one DynamoDB table only"
  policy      = data.aws_iam_policy_document.app_task.json
}

resource "aws_iam_role_policy_attachment" "app_task" {
  role       = aws_iam_role.app_task.name
  policy_arn = aws_iam_policy.app_task.arn
}
