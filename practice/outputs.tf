output "bucket_name" {
  description = "練習用バケットの名前"
  value       = module.app_bucket.bucket_name
}

output "bucket_arn" {
  description = "練習用バケットのARN"
  value       = module.app_bucket.bucket_arn
}
