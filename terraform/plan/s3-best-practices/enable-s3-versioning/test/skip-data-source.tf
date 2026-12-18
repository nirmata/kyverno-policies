terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.16"
    }
  }

  required_version = ">= 1.2.0"
}

provider "aws" {
  region = "us-west-2"
}

resource "aws_s3_object" "readme" {
  bucket  = "existing-bucket-demo-18012003"
  key     = "README.txt"
  content = "This bucket is managed outside this configuration."
}

# Reads a bucket that this configuration does not manage.
data "aws_s3_bucket" "existing" {
  bucket = aws_s3_object.readme.bucket
}

output "existing_bucket_region" {
  value = data.aws_s3_bucket.existing.region
}
