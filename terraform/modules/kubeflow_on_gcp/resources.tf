# ======================================
# GKE Cluster（デフォルトVPC使用、Public Node）
# ======================================
resource "google_container_cluster" "kubeflow_pipeline" {
  name     = var.cluster_name
  location = var.zone
  project  = var.project_id

  network    = google_compute_network.vpc.name
  subnetwork = google_compute_subnetwork.subnet.name

  # デフォルト NP を別途管理したい場合は true にするが、
  # ここでは gcloud 相当を短く再現するため default を使わず別 NP を作成
  remove_default_node_pool = true
  initial_node_count       = var.initial_node_count

  # --enable-ip-alias
  networking_mode = "VPC_NATIVE"
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Workload Identity設定
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  # Private Node設定
  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  master_authorized_networks_config {
    cidr_blocks {
      # IAM認証かかってるのでIP制限はしない
      cidr_block = "0.0.0.0/0"
    }
  }

  deletion_protection = false
}

# Primary Node Pool（最小構成）
resource "google_container_node_pool" "primary_node_pool" {
  name               = "primary-node-pool"
  location           = var.zone
  cluster            = google_container_cluster.kubeflow_pipeline.name
  initial_node_count = 1

  node_config {
    machine_type = var.primary_node_pool_machine_type
    workload_metadata_config { mode = "GKE_METADATA" }
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

resource "google_container_node_pool" "gpu_node_pool" {
  name               = "gpu-node-pool"
  location           = var.zone
  cluster            = google_container_cluster.kubeflow_pipeline.name
  initial_node_count = 0

  node_config {
    preemptible  = true
    machine_type = var.gpu_node_pool_machine_type

    guest_accelerator {
      type  = var.accelerator_type
      count = var.accelerator_count_per_node

      gpu_driver_installation_config {
        gpu_driver_version = "DEFAULT"
      }
    }

    workload_metadata_config { mode = "GKE_METADATA" }
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  autoscaling {
    min_node_count = 0
    max_node_count = 10
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

resource "google_container_node_pool" "cpu_node_pool" {
  name               = "cpu-node-pool"
  location           = var.zone
  cluster            = google_container_cluster.kubeflow_pipeline.name
  initial_node_count = 0

  node_config {
    preemptible  = true
    machine_type = var.cpu_node_pool_machine_type

    workload_metadata_config { mode = "GKE_METADATA" }
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  autoscaling {
    min_node_count = 0
    max_node_count = 20
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

# ======================================
# GCS Bucket for Kubeflow Artifacts
# ======================================
resource "google_storage_bucket" "kubeflow_artifacts" {
  name     = var.bucket_name
  location = var.region

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}

# ======================================
# Cloud SQL for Kubeflow ML Metadata
# ======================================
resource "google_sql_database_instance" "kubeflow_db" {
  name             = var.db_instance_name
  database_version = "MYSQL_8_0"
  region           = var.region
  project          = var.project_id

  settings {
    tier = var.db_instance_tier

    # IP configuration - Private IP Only for security
    ip_configuration {
      ipv4_enabled    = false # Public IP無効化
      private_network = google_compute_network.vpc.id

      # Private Service Connectingを有効化
      # enable_private_path_for_google_cloud_services = true
    }

    # MySQL 8.0でMLMDの互換性を確保するためのフラグ設定
    database_flags {
      name  = "default_authentication_plugin"
      value = "mysql_native_password"
    }

    backup_configuration {
      enabled    = true
      start_time = "03:00" # 毎日03:00にバックアップ
      location   = var.region


      backup_retention_settings {
        retained_backups = 7
        retention_unit   = "COUNT"
      }
    }
    maintenance_window {
      day          = 6
      hour         = 18 # Sunday 03:00 in JST (UTC+9)
      update_track = "stable"
    }
  }

  # Deletion protection
  deletion_protection = true
}

# Create database for Kubeflow ML Metadata
resource "google_sql_database" "metadb" {
  name     = "metadb"
  instance = google_sql_database_instance.kubeflow_db.name
  project  = var.project_id
}

resource "google_sql_database" "cachedb" {
  name     = "cachedb"
  instance = google_sql_database_instance.kubeflow_db.name
  project  = var.project_id
}

resource "google_sql_database" "mlpipeline" {
  name     = "mlpipeline"
  instance = google_sql_database_instance.kubeflow_db.name
  project  = var.project_id
}

# Recreate root user with native password authentication
resource "google_sql_user" "root_user" {
  name     = "root"
  instance = google_sql_database_instance.kubeflow_db.name
  password = var.db_password
  project  = var.project_id
  host     = "10.2.%" # GKE Podに充てられたネットワーク範囲
}
