import os

import kfp

host = os.environ["KUBEFLOW_HOST"]
iap_client_id = os.environ["IAP_CLIENT_ID"]
pipeline_name = os.environ["PIPELINE_NAME"]
pipeline_version_name = os.environ["PIPELINE_VERSION_NAME"]
pkg = os.environ["PIPELINE_PACKAGE"]
iap_id_token = os.environ["IAP_ID_TOKEN"]

client = kfp.Client(
    host=f"{host}/pipeline", client_id=iap_client_id, existing_token=iap_id_token
)

pipeline_id = client.get_pipeline_id(pipeline_name)
if pipeline_id:
    # If the pipeline already exists, upload a new version
    client.upload_pipeline_version(
        pipeline_package_path=pkg,
        pipeline_version_name=pipeline_version_name,
        pipeline_id=pipeline_id,
    )
else:
    # If the pipeline does not exist, create a new pipeline
    client.upload_pipeline(
        pipeline_package_path=pkg,
        pipeline_name=pipeline_name,
    )

print(
    f"Successfully deployed pipeline '{pipeline_name}' version '{pipeline_version_name}'."
)
