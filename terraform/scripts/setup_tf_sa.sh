#!/bin/bash
#
# setup_tf_sa.sh - Terraform Service Account Setup Script
#
# Purpose:
#   Terraformによる自動化の前提となるGCPリソースを手動で初期設定する
#   - Terraform実行用のサービスアカウント作成
#   - 必要なIAM権限の付与
#   - Terraform state管理用のGCSバケット作成
#
# Usage:
#   ./scripts/setup_tf_sa.sh
#
# Prerequisites:
#   - gcloud CLI がインストール済み
#   - 対象プロジェクトに対する Owner 権限
#   - gcloud auth login 実行済み
#

set -e

PROJECT={your-gcp-project-id}  # ここを対象のGCPプロジェクトIDに置き換える
TF_SA_NAME=kubeflow-terraform
TF_SA=${TF_SA_NAME}@${PROJECT}.iam.gserviceaccount.com
# TFSTATE_BUCKET={your-tfstate-bucket}  # GCS backendを使う場合はコメント解除してバケット名を設定

echo "Creating Terraform Service Account for project: $PROJECT"

# サービスアカウント作成（既に存在する場合はスキップ）
if ! gcloud iam service-accounts describe $TF_SA --project=$PROJECT >/dev/null 2>&1; then
    echo "Creating service account: $TF_SA"
    gcloud iam service-accounts create $TF_SA_NAME \
        --display-name="Terraform Service Account" \
        --description="Service account for Terraform operations" \
        --project=$PROJECT
else
    echo "Service account already exists: $TF_SA"
fi

echo "Assigning IAM roles..."

# 基本権限 - GKE、GCS、その他リソースの作成・編集・削除
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/editor"

# GKE管理権限 - Kubeflow Pipelines用クラスター構築
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/container.admin"

# GCS管理権限 - Kubeflow artifacts & Terraform state バケット管理
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/storage.admin"

# サービスアカウント管理権限 - Workload Identity用SA作成
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/iam.serviceAccountAdmin"

# Workload Identity管理権限 - GitHub Actions認証設定
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/iam.workloadIdentityPoolAdmin"

# Project IAM管理権限 - Terraform によるサービスアカウントのIAM権限付与
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/resourcemanager.projectIamAdmin"

# API管理権限 - 必要なGCP APIの動的有効化
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/serviceusage.serviceUsageAdmin"

# Cloud SQL管理権限
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/cloudsql.admin"

# ネットワーク管理権限
gcloud projects add-iam-policy-binding $PROJECT \
    --member="serviceAccount:${TF_SA}" --role="roles/compute.networkAdmin"

# Optional: Terraform state用のGCSバケット作成
# ローカルstateを使う場合はコメントアウトのまま
# echo "Creating Terraform state bucket: $TFSTATE_BUCKET"
# if ! gsutil ls gs://$TFSTATE_BUCKET >/dev/null 2>&1; then
#     gsutil mb -p $PROJECT -l asia-northeast1 gs://$TFSTATE_BUCKET
#     gsutil versioning set on gs://$TFSTATE_BUCKET
# else
#     echo "Bucket already exists: gs://$TFSTATE_BUCKET"
# fi

echo "Setup completed successfully!"
