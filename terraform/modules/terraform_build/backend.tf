# Terraform Backend Configuration
#
# This module is intended for manual execution during bootstrap.
# Backend configuration should be managed at the root level if needed.
# By default, uses local state storage.
#
# Example: GCS Backend
# terraform {
#   backend "gcs" {
#     bucket = "your-tfstate-bucket"
#     prefix = "terraform-build/state"
#   }
# }
#
# Example: S3 Backend
# terraform {
#   backend "s3" {
#     bucket = "your-tfstate-bucket"
#     key    = "terraform-build/state/terraform.tfstate"
#     region = "us-east-1"
#   }
# }
