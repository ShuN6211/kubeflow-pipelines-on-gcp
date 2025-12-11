variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "project_number" {
  description = "GCP Project Number"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
}

variable "zone" {
  description = "GCP Zone"
  type        = string
}

variable "vpc_name" {
  description = "VPC network name"
  type        = string
}

variable "subnet_name" {
  description = "VPC subnetwork name"
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
}

variable "initial_node_count" {
  description = "Initial node count for the GKE cluster"
  type        = number
}

variable "primary_node_pool_machine_type" {
  description = "Machine type for the primary node pool"
  type        = string
}

variable "cpu_node_pool_machine_type" {
  description = "Machine type for the CPU node pool"
  type        = string
  default     = "n1-standard-16"
}

variable "gpu_node_pool_machine_type" {
  description = "Machine type for the GPU node pool"
  type        = string
  default     = "n1-standard-8"
}

variable "accelerator_type" {
  description = "Type of the GPU accelerator"
  type        = string
  default     = "nvidia-tesla-t4"
}

variable "accelerator_count_per_node" {
  description = "Number of GPU accelerators per node"
  type        = number
  default     = 1
}

variable "bucket_name" {
  description = "Name of the GCS bucket for artifacts"
  type        = string
}

variable "db_instance_name" {
  description = "Name of the Cloud SQL database instance"
  type        = string
}

variable "db_password" {
  description = "Root password for Cloud SQL instance"
  type        = string
  sensitive   = true
}

variable "db_instance_tier" {
  description = "Tier for the Cloud SQL instance"
  type        = string
}
