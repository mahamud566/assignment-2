#!/bin/bash
set -euo pipefail
source /opt/my-app/deploy.env

aws ecr get-login-password --region "$AWS_REGION" \
  | docker login --username AWS --password-stdin "$ECR_REGISTRY"

docker pull "$ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG"

docker run -d --name my-app --restart unless-stopped \
  -p 80:8080 \
  --env-file /opt/my-app/app.env \
  "$ECR_REGISTRY/$ECR_REPOSITORY:$IMAGE_TAG"
