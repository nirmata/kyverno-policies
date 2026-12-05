variable "bucket_name" {
  type = string
}

variable "log_bucket_name" {
  type    = string
  default = null
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_logging" "this" {
  count = var.log_bucket_name == null ? 0 : 1

  bucket        = aws_s3_bucket.this.id
  target_bucket = var.log_bucket_name
  target_prefix = "log/"
}
