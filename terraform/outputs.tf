# Output values from Kubeflow Pipelines module

output "cluster_name" {
  description = "Name of the GKE cluster"
  value       = module.kubeflow_pipelines.cluster_name
}

output "cloud_sql_instance_name" {
  description = "Name of the Cloud SQL instance"
  value       = module.kubeflow_pipelines.cloud_sql_instance_name
}

output "cloud_sql_private_ip" {
  description = "Private IP address of the Cloud SQL instance"
  value       = module.kubeflow_pipelines.cloud_sql_private_ip
}

output "artifacts_bucket_name" {
  description = "Name of the artifacts storage bucket"
  value       = module.kubeflow_pipelines.artifacts_bucket_name
}
