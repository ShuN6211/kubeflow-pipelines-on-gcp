# https://github.com/kubeflow/pipelines/blob/master/manifests/kustomize/gcp-workload-identity-setup.sh
# このスクリプトの内容をterraform化
locals {
  # Base KSAs from the script
  base_system_ksa = [
    "ml-pipeline-ui",
    "ml-pipeline-visualizationserver"
  ]

  base_user_ksa = [
    "pipeline-runner",
    "kubeflow-pipelines-container-builder",
    "kubeflow-pipelines-viewer"
  ]

  # Final KSA lists
  system_ksa = local.base_system_ksa
  user_ksa   = local.base_user_ksa
}

# Google Service Accounts
resource "google_service_account" "kfp_system" {
  account_id   = "kfp-system"
  display_name = "KFP System Service Account"
  description  = "Service account for Kubeflow Pipelines system components"
  project      = var.project_id
}

resource "google_service_account" "kfp_user" {
  account_id   = "kfp-user"
  display_name = "KFP User Service Account"
  description  = "Service account for Kubeflow Pipelines user workloads"
  project      = var.project_id
}

# Workload Identity bindings for System GSA
resource "google_service_account_iam_member" "system_workload_identity" {
  for_each = toset(local.system_ksa)

  service_account_id = google_service_account.kfp_system.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[kubeflow/${each.value}]"
}

# Workload Identity bindings for User GSA
resource "google_service_account_iam_member" "user_workload_identity" {
  for_each = toset(local.user_ksa)

  service_account_id = google_service_account.kfp_user.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[kubeflow/${each.value}]"
}

# Cloud SQL Client on System GSA
resource "google_project_iam_member" "system_cloudsql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.kfp_system.email}"
}

# Storage Admin on artifacts bucket for System GSA
resource "google_storage_bucket_iam_member" "system_storage_admin" {
  bucket = google_storage_bucket.kubeflow_artifacts.name
  role   = "roles/storage.admin"
  member = "serviceAccount:${google_service_account.kfp_system.email}"
}

# IAM Permissions for User GSA (Project Editor for development)
# WARNING: This grants broad permissions for development/testing only
resource "google_project_iam_member" "user_editor" {
  project = var.project_id
  role    = "roles/editor"
  member  = "serviceAccount:${google_service_account.kfp_user.email}"
}

resource "google_project_iam_member" "user_secret_accessor" {
  project = var.project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.kfp_user.email}"
}
