output "workload_identity_pool_name" {
  description = "The name of the workload identity pool"
  value       = google_iam_workload_identity_pool.ga_pool.name
}

output "workload_identity_provider_name" {
  description = "The name of the workload identity provider"
  value       = google_iam_workload_identity_pool_provider.ga_provider.name
}

output "service_account_email" {
  description = "The email of the terraform service account"
  value       = data.google_service_account.terraform_sa.email
}
