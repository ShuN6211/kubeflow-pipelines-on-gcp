# Terraform Backend Configuration
#
# Uncomment and configure the backend based on your needs.
# By default, Terraform uses local state storage.
#
# Example: GCS Backend
# terraform {
#   backend "gcs" {
#     bucket = "your-tfstate-bucket"
#     prefix = "terraform/state"
#   }
# }
#
# Example: S3 Backend
# terraform {
#   backend "s3" {
#     bucket = "your-tfstate-bucket"
#     key    = "terraform/state/terraform.tfstate"
#     region = "us-east-1"
#   }
# }
