variable "bucket_name" {
  type = string
}

variable "versioning_status" {
  type = string
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

module "versioning" {
  source = "../s3-bucket-versioning"

  bucket = aws_s3_bucket.this.id
  status = var.versioning_status
}
