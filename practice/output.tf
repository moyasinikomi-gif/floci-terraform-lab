output "bucket_name" {
  description = "練習用バケットの名前"
  value       = aws_s3_bucket.practice.bucket
}

output "bucket_arn" {
  description = "練習用バケットのARN"
  value       = aws_s3_bucket.practice.arn
}
