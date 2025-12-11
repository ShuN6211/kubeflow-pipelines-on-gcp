# kfp-project

## 概要

このリポジトリではKubeflow Pipelinesを使った機械学習パイプラインの開発・デプロイを行います。

- GCP上にデプロイしたKubeflow Pipelines v2
  - 機械学習実験基盤としての利用
  - GitOpsアプローチによるCI/CDパイプラインの構築

## リポジトリ構成

```shell
.
├── .github/
│   └── workflows/          # CI/CDワークフロー定義
├── kfp_project/
│   ├── components/         # 再利用可能なコンポーネント
│   ├── pipelines/          # パイプライン定義
│   └── utils/              # ユーティリティ関数
├── manifests/
│   ├── iap-host/           # IAP設定用マニフェスト
│   └── kustomize/          # Kubeflow Pipelines Kustomize設定
├── terraform/
│   ├── modules/            # Terraformモジュール
│   │   ├── kubeflow_on_gcp/
│   │   └── terraform_build/
│   └── scripts/            # セットアップスクリプト
├── pyproject.toml
├── README.md
└── uv.lock
```

- 現状では以下のような役割，使い方を想定している．
- kfp_project
  - pipelines
    - 各パイプラインの実装置き場
  - components
    - 再利用が可能なcomponentの集合
    - 例えば前処理，正規化，通知など
  - utils
    - 使い回しできるメソッドやらの置き場所、例えばKFP backendへのsubmitなど
    - その他なんでも

## 開発者向け

- このリポジトリをforkまたはcloneして自分のremoteリポジトリを用意する
- uvをinstallする
  - <https://docs.astral.sh/uv/getting-started/installation/>
  - uvコマンドが動いていることを確認してください.
- 以下の順にコマンドを実行してsetup

```shell
git clone git@github.com:<your-org>/kfp-project.git
cd kfp-project
uv sync
uv run pre-commit install
```

## pipelineのコンパイル

- `KFP CLI`を使用してコンパイルすることで、yamlが出力される.
- これを実行基盤にサブミットすることで使える.

```shell
# 実行例
uv run kfp dsl compile --py kfp_project/pipelines/hello_world/pipeline_def.py --output outputs/hello-world.yaml
```

pipelineのコンパイル & サブミットはCI/CDでも動くのでそちらに任せても可

## デプロイ方法

### 前提条件

- gcloud CLI がインストール済み
- 対象プロジェクトに対する Owner 権限
- gcloud auth login 実行済み

### Phase 1: 初期セットアップ

この手順は手動で実行をする必要があります．Secretの設定などが必要なのでforkして使用するようにしてください．

#### 1. Terraform用サービスアカウント作成

```shell
# setup_tf_sa.sh を編集して PROJECT を設定
cd terraform/scripts
# PROJECT={your-gcp-project-id} を自分のプロジェクトIDに置き換え

# スクリプトを実行
./setup_tf_sa.sh
```

#### 2. Workload Identity設定

```shell
cd terraform/modules/terraform_build

# terraform.tfvars.template をコピーして編集, またはdefaultを設定
cp terraform.tfvars.template terraform.tfvars
# terraform.tfvars を編集して自分の値を設定
# project_id, github_owner, github_repository, terraform_service_account を更新

# CICDに必要になるリソースのみ先に作成
terraform init
terraform fmt -recursive
terraform plan
terraform apply
```

#### 3. GitHub Secrets登録

```shell
# Workload Identity Provider IDを取得
gcloud iam workload-identity-pools providers describe ga-provider \
  --workload-identity-pool="ga-pool" \
  --location="global" \
  --project="{your_project_id}" \
  --format="value(name)"

# GitHub Secretsに登録
gh secret set WORKLOAD_IDENTITY_PROVIDER --body "取得した値"
gh secret set TERRAFORM_SERVICE_ACCOUNT --body "kubeflow-terraform@{your_project_id}.iam.gserviceaccount.com"
gh secret set DB_PASSWORD --body "secure-database-password"
gh secret set KUBEFLOW_HOST --body "https://kubeflow.example.net"  # 独自ドメインのURL
```

#### 4. ドメインの用意(独自ドメインで公開する場合)

適当なドメインを用意してください．
`kubeflow.example.net`

ドメインを用意したら、以下のファイルを編集してください：

```yaml
# manifests/iap-host/certificate.yaml
spec:
  domains:
    - kubeflow.example.net  # ← 自分のドメインに置き換える
```

#### 5. IAP設定（独自ドメインで公開する場合）

IAPクライアントは手動で作成してGitHub Secretsに登録してください：

1. [Google Cloud Console > APIs & Credentials](https://console.cloud.google.com/apis/credentials)
2. 「OAuth 2.0 クライアント ID」を作成（ウェブアプリケーション）
3. GitHub Secretsに登録：

```shell
gh secret set IAP_CLIENT_ID --body "作成したクライアントID"
gh secret set IAP_CLIENT_SECRET --body "作成したクライアントシークレット"
```

### Phase 2: インフラストラクチャ構築

ここからはCICDからでも可能(Actionsから手動実行). CICDを利用することを推奨します．

#### 6. 残りのリソース作成

##### CICD

CI/CDで実行する場合は、以下のいずれかの方法を選択：

**方法1: terraform.tfvarsをgit管理に含める**

- `terraform.tfvars.template`をコピーして`terraform.tfvars`を作成し、値を設定してcommit/push
- プロジェクトIDなどの情報が公開されるため、プライベートリポジトリで管理すること

**方法2: terraform moduleのvariablesのdefault値を編集する**

`terraform/modules/kubeflow_on_gcp/variables.tf` を編集して、必要な変数にdefault値を追加：

```terraform
variable "project_id" {
  description = "GCP Project ID"
  type        = string
  default     = "my-gcp-project-id"
}

variable "project_number" {
  description = "GCP Project Number"
  type        = string
  default     = "123456789012"
}

# 他の必須変数も同様にdefault値を設定
# region, zone, cluster_name, bucket_name, db_instance_name など
```

##### local

```shell
cd terraform

# terraform.tfvars.template をコピーして編集
cp terraform.tfvars.template terraform.tfvars
# terraform.tfvars を編集して自分の値を設定
# project_id, project_number, bucket_name などを更新

# 環境変数でDBパスワードを設定
export TF_VAR_db_password="secure-database-password"

# Terraform実行
terraform init
terraform plan
terraform apply
```

## Kubeflow Pipelines のデプロイ

### 事前準備

- GKEクラスターが構築されていて`kubectl`が打てる
- IAP OAuth クライアントが作成済み

### 環境変数・設定値について

#### Secret系（環境変数で管理）

CI/CD・localともに環境変数から取得されます。CI/CDではGitHub Secretsに登録：

| 環境変数 | 説明 |
|---------|------|
| `IAP_CLIENT_ID` | IAP OAuth クライアントID |
| `IAP_CLIENT_SECRET` | IAP OAuth クライアントシークレット |
| `DB_PASSWORD` | Cloud SQL で設定したパスワード |

#### プロジェクト固有値（ファイル編集で管理）

CI/CDではファイルを直接編集してcommit、localでは環境変数+envsubstでも可：

| 値 | 編集対象ファイル |
|---|----------------|
| `GCP_PROJECT_ID` | `manifests/kustomize/env/custom-dev/workload-identity-patch.yaml` |
| `GCS_BUCKET_NAME` | `manifests/kustomize/env/custom-dev/kustomization.yaml` |
| `CLOUD_SQL_PRIVATE_IP` | `manifests/kustomize/env/custom-dev/cloud-sql-patch.yaml` |
| ドメイン名 | `manifests/iap-host/certificate.yaml` |

#### Cloud SQL Private IP の取得方法

Terraform の output から取得：

```shell
cd terraform/
terraform output -raw cloud_sql_private_ip
```

または GCP コンソールから：Cloud SQL → インスタンス選択 → 接続 → プライベート IP アドレス をコピー

### デプロイ手順

#### CICD

`deploy-kubeflow-manifests` workflow を手動でトリガー（workflow_dispatch）．プロジェクト固有値は事前にファイルを編集してcommitしておく．

#### local

環境変数を設定：

```shell
export IAP_CLIENT_ID="your-client-id"
export IAP_CLIENT_SECRET="your-client-secret"
export DB_PASSWORD="your-db-password"
# 以下はファイル編集済みなら不要、envsubstで置換する場合は設定
export GCP_PROJECT_ID="your-project-id"
export GCS_BUCKET_NAME="your-kfp-artifacts-bucket"
export CLOUD_SQL_PRIVATE_IP="your-cloud-sql-private-ip"
export PIPELINE_VERSION=2.14.4
```

**クラスタスコープリソースの適用**：

```shell
# CRDs、ClusterRoles等を先に適用
kubectl apply -k "github.com/kubeflow/pipelines/manifests/kustomize/cluster-scoped-resources?ref=$PIPELINE_VERSION"
kubectl wait --for condition=established --timeout=60s crd/applications.app.k8s.io
```

**統合デプロイ実行**：

```shell
# カスタムkustomizationによる統合デプロイ（環境変数が自動的にSecretに変換される）
kubectl kustomize manifests/kustomize/env/custom-dev/ | envsubst | kubectl apply -f -
```

これで以下が一度にデプロイされます：

- Kubeflow Pipelines コンポーネント（inverse-proxy除く）
  - 独自ドメインを使用しない場合はinverse-proxyを入れて独自ドメインのパッチを外す
- IAP BackendConfig
- Google Managed Certificate
- Ingress with SSL
- ObjectStore設定（GCS）
- IAP Secret（環境変数から自動生成）

### アクセス方法

SSL証明書がプロビジョニングされたら（通常15-20分）、用意したURLでアクセス可能：

```url
https://kubeflow.example.net/
```

inverse-proxyを使用する場合は`pipeline-install-config`という名前のconfigmapにurlが記述されているのでそこにアクセスするかport forwardする．
`kubectl port-forward -n kubeflow svc/ml-pipeline-ui 8080:80`
<http://localhost:8080> にアクセス

### デプロイ確認

```shell
# Podの状態確認
kubectl get pods -n kubeflow

# Ingress確認
kubectl get ingress -n kubeflow
```

などでヘルスチェック．エラーがあれば`kubectl describe`などで詳細を確認する．
