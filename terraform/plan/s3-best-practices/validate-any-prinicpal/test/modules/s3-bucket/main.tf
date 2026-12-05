variable "bucket_name" {
  type = string
}

variable "principal" {
  type = any
}

resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name
}

resource "aws_s3_bucket_policy" "this" {
  bucket = aws_s3_bucket.this.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicRead"
        Effect    = "Allow"
        Principal = var.principal
        Action    = ["s3:GetObject"]
        Resource  = ["arn:aws:s3:::${var.bucket_name}/*"]
      }
    ]
  })
}
