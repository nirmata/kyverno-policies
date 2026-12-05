variable "bucket_name" {
  type = string
}

variable "lifecycle_rule_status" {
  type = string
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    id     = "rule-1"
    status = var.lifecycle_rule_status
  }
}
