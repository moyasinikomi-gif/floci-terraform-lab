resource "aws_s3_bucket" "practice" {
  bucket        = "practice-bucket-001"
  force_destroy = true

  tags = {
    Name        = "practice-bucket-001"
    Environment = "Dev"
  }
}
