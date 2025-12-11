# Variables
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

variable "cluster_name" {
  description = "GKE Cluster Name"
  type        = string
}

variable "bucket_name" {
  description = "GCS Bucket Name for Kubeflow Artifacts"
  type        = string
}

variable "db_instance_name" {
  description = "Cloud SQL Instance Name"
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
}

variable "gpu_node_pool_machine_type" {
  description = "Machine type for the GPU node pool"
  type        = string
}

variable "accelerator_type" {
  description = "Type of the GPU accelerator"
  type        = string
}

variable "accelerator_count_per_node" {
  description = "Number of GPU accelerators per node"
  type        = number
}

variable "db_instance_tier" {
  description = "Tier for the Cloud SQL instance"
  type        = string
}

variable "db_password" {
  description = "Database password (from GitHub Secrets via TF_VAR_db_password)"
  type        = string
  sensitive   = true
}

# APIの有効化
resource "google_project_service" "container" {
  project            = var.project_id
  service            = "container.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "sql" {
  project            = var.project_id
  service            = "sqladmin.googleapis.com"
  disable_on_destroy = false
}

# Shared Global Static IP for Kubeflow UI
resource "google_compute_global_address" "kfp_ui_ip" {
  name         = "kfp-ui-ip"
  project      = var.project_id
  address_type = "EXTERNAL"
  ip_version   = "IPV4"
}

module "kubeflow_pipelines" {
  source = "./modules/kubeflow_on_gcp"

  project_id                     = var.project_id
  project_number                 = var.project_number
  region                         = var.region
  zone                           = var.zone
  cluster_name                   = var.cluster_name
  vpc_name                       = var.vpc_name
  subnet_name                    = var.subnet_name
  initial_node_count             = var.initial_node_count
  primary_node_pool_machine_type = var.primary_node_pool_machine_type
  cpu_node_pool_machine_type     = var.cpu_node_pool_machine_type
  gpu_node_pool_machine_type     = var.gpu_node_pool_machine_type
  accelerator_type               = var.accelerator_type
  accelerator_count_per_node     = var.accelerator_count_per_node
  bucket_name                    = var.bucket_name
  db_instance_name               = var.db_instance_name
  db_instance_tier               = var.db_instance_tier
  db_password                    = var.db_password
}
