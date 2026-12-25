variable "bucket_name" {
  type = string
}

variable "replication_role_arn" {
  type = string
}

variable "destination_bucket_arn" {
  type = string
}

variable "replication_status" {
  type = string
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_replication_configuration" "this" {
  # Must have bucket versioning enabled first
  depends_on = [aws_s3_bucket_versioning.this]

  role   = var.replication_role_arn
  bucket = aws_s3_bucket.this.id

  rule {
    id     = "foobar"
    status = var.replication_status

    filter {
      prefix = "foo"
    }

    destination {
      bucket        = var.destination_bucket_arn
      storage_class = "STANDARD"
    }

    delete_marker_replication {
      status = "Enabled"
    }
  }
}
