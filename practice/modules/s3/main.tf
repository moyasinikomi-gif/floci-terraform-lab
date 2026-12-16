resource "aws_s3_bucket" "this" {
  bucket        = var.bucket_name
  force_destroy = var.settings.force_destroy
  tags          = var.tags
}

resource "aws_s3_bucket_versioning" "this" {
  count  = var.settings.versioning ? 1 : 0 # ON なら1個、OFF なら0個
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}
