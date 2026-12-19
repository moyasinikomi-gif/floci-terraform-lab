module "app_bucket" {
  source      = "./modules/s3"
  bucket_name = var.bucket_name
  settings = {
    force_destroy = true
    versioning    = true
  }
  tags = {
    Name        = var.bucket_name
    Environment = "Dev"
    Owner       = "moyasi"
  }
}
moved {
  from = aws_s3_bucket.practice
  to   = module.app_bucket.aws_s3_bucket.this
}
