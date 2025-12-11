variable "project_id" {
  description = "The project id in which the resources will be created"
  type        = string
}

variable "github_owner" {
  description = "The owner of the GitHub repository"
  type        = string
}

variable "github_repository" {
  description = "The name of the GitHub repository"
  type        = string
}

variable "terraform_service_account" {
  description = "The service account used by Terraform"
  type        = string
}
