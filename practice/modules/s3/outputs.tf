output "bucket_name" {
  description = "バケット名"
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "バケットARN"
  value       = aws_s3_bucket.this.arn
}
