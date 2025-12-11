"""Component to retrieve secrets from GCP Secret Manager."""

from kfp import dsl


@dsl.component(
    base_image="python:3.12-slim",
    packages_to_install=[
        "google-cloud-secret-manager==2.20.2",
    ],
)
def get_secret_from_gcp(
    secret_path: str,
    version: str = "latest",
) -> str:
    """
    Retrieve a secret from GCP Secret Manager.

    Args:
        secret_path: GCP Secret Manager secret path (e.g., "projects/PROJECT_ID/secrets/SECRET_NAME")
        version: Secret version to retrieve (default: "latest")

    Returns:
        secret_value: The secret value as a string
    """
    from google.cloud import secretmanager

    client = secretmanager.SecretManagerServiceClient()

    name = f"{secret_path}/versions/{version}"
    response = client.access_secret_version(request={"name": name})
    secret_value = response.payload.data.decode("UTF-8")

    return secret_value
