output "bucket_name" {
  description = "アプリ用 S3 バケット名"
  value       = aws_s3_bucket.app.bucket
}

output "table_name" {
  description = "DynamoDB テーブル名"
  value       = aws_dynamodb_table.items.name
}

output "role_name" {
  description = "ECS タスクロール名"
  value       = aws_iam_role.app_task.name
}

output "role_arn" {
  description = "ECS タスクロール ARN"
  value       = aws_iam_role.app_task.arn
}

output "policy_arn" {
  description = "タスクロールに付けたカスタマー管理ポリシーの ARN"
  value       = aws_iam_policy.app_task.arn
}

output "bucket_arn" {
  description = "アプリ用 S3 バケットの ARN"
  value       = aws_s3_bucket.app.arn
}

output "table_arn" {
  description = "DynamoDB テーブルの ARN"
  value       = aws_dynamodb_table.items.arn
}
