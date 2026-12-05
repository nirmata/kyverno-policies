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

module "s3_bucket" {
  source = "./modules/s3-bucket"

  bucket_name                  = "test-bucket-module-demo-18012003"
  abort_incomplete_upload_days = 7
}
