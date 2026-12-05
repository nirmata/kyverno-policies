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

  bucket_name            = "tf-test-bucket-source-module-12345"
  replication_role_arn   = "arn:aws:iam::123456789012:role/tf-iam-role-replication-12345"
  destination_bucket_arn = "arn:aws:s3:::tf-test-bucket-destination-12345"
  replication_status     = "Disabled"
}
